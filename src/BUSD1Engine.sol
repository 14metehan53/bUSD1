// SPDX-License-Identifier: MIT

pragma solidity ^0.8.39;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {BUSD1} from "src/BUSD1.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

/**
 * @title  bUSD1Engine
 * @author 14metehan53
 * @notice The system is designed to be as minimal as possible, and have the tokens maintain a 1 token == $1 peg.
 */
contract BUSD1Engine is ReentrancyGuard {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/
    error BUSD1Engine__NeedsMoreThanZero();
    error BUSD1Engine__TokenAddressesAndPriceFeedAddressesAmountsDontMatch();
    error BUSD1Engine__TokenNotAllowed(address token);
    error BUSD1Engine__TransferFailed();
    error BUSD1Engine__BreaksHealthFactor(uint256 healthFactor);
    error BUSD1Engine__MintFailed();
    error BUSD1Engine__HealthFactorOk();
    error BUSD1Engine__HealthFactorNotImproved();

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10;
    uint256 private constant PRECISION = 1e18;
    uint256 private constant LIQUIDATION_THRESHOLD = 50;
    uint256 private constant LIQUIDATION_PRECISION = 100;
    uint256 private constant MIN_HEALTH_FACTOR = 1e18;
    uint256 private constant LIQUIDATION_BONUS = 10;

    mapping(address token => address priceFeed) private s_priceFeeds;
    mapping(address user => mapping(address token => uint256 amount)) private s_collateralDeposited;
    mapping(address user => uint256 amountBusd1Minted) private s_Busd1Minted;
    address[] private s_collateralTokens;

    BUSD1 private immutable i_busd1;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event CollateralDeposited(address indexed user, address indexed token, uint256 indexed amount);
    event CollateralRedeemed(
        address indexed redeemedFrom, address indexed redeemedTo, address indexed token, uint256 amount
    );

    /*//////////////////////////////////////////////////////////////
                               MODIFIERS
    //////////////////////////////////////////////////////////////*/
    modifier moreThanZero(uint256 amount) {
        if (amount <= 0) {
            revert BUSD1Engine__NeedsMoreThanZero();
        }
        _;
    }

    modifier isAllowedToken(address token) {
        if (s_priceFeeds[token] == address(0)) {
            revert BUSD1Engine__TokenNotAllowed(token);
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    constructor(address[] memory tokenAddresses, address[] memory priceFeedAddresses, address busd1Address) {
        if (tokenAddresses.length != priceFeedAddresses.length) {
            revert BUSD1Engine__TokenAddressesAndPriceFeedAddressesAmountsDontMatch();
        }

        for (uint256 i = 0; i < tokenAddresses.length; i++) {
            /*
             * Map each accepted collateral token address to its corresponding USD price feed address
             * WETH → ETH/USD Price Feed
             * WBTC → BTC/USD Price Feed
             */
            s_priceFeeds[tokenAddresses[i]] = priceFeedAddresses[i];

            // Add the wETH or wBTC addresses accepted by the protocol to the array
            s_collateralTokens.push(tokenAddresses[i]);
        }

        i_busd1 = BUSD1(busd1Address);
    }

    /*//////////////////////////////////////////////////////////////
                           EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function depositCollateralForBusd1() external {}

    /**
     * @param tokenCollateralAddress The address of the token to deposit as collateral
     * @param amountCollateral The amount of collateral to deposit
     */
    function depositCollateral(address tokenCollateralAddress, uint256 amountCollateral)
        public
        isAllowedToken(tokenCollateralAddress)
        moreThanZero(amountCollateral)
        nonReentrant
    {
        // msg.sender (user) → wETH → 1.20 wETH
        s_collateralDeposited[msg.sender][tokenCollateralAddress] += amountCollateral;
        emit CollateralDeposited(msg.sender, tokenCollateralAddress, amountCollateral);

        bool success = IERC20(tokenCollateralAddress).transferFrom(msg.sender, address(this), amountCollateral);
        if (!success) {
            revert BUSD1Engine__TransferFailed();
        }
    }

    /**
     *
     * @param tokenCollateralAddress the address of the token to deposit as collateral
     * @param amountCollateral The amount of collateral to deposit
     * @param amountBusd1ToMint The amount of bUSD1 to mint
     * @notice This function will deposit your collateral and mint bUSD1 in one transaction
     */
    function depositCollateralAndMintBusd1(
        address tokenCollateralAddress,
        uint256 amountCollateral,
        uint256 amountBusd1ToMint
    ) external {
        depositCollateral(tokenCollateralAddress, amountCollateral);
        mintBusd1(amountBusd1ToMint);
    }

    function redeemCollateralForBusd1(
        address tokenCollateralAddress,
        uint256 amountCollateral,
        uint256 amountBusd1ToBurn
    ) external {
        burnBusd1(amountBusd1ToBurn);
        redeemCollateral(tokenCollateralAddress, amountCollateral);
    }

    function redeemCollateral(address tokenCollateralAddress, uint256 amountCollateral)
        public
        moreThanZero(amountCollateral)
        nonReentrant
    {
        _redeemCollateral(tokenCollateralAddress, amountCollateral, msg.sender, msg.sender);
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    function _redeemCollateral(address tokenCollateralAddress, uint256 amountCollateral, address from, address to)
        private
    {
        s_collateralDeposited[from][tokenCollateralAddress] -= amountCollateral;
        emit CollateralRedeemed(from, to, tokenCollateralAddress, amountCollateral);

        bool success = IERC20(tokenCollateralAddress).transfer(to, amountCollateral);
        if (!success) {
            revert BUSD1Engine__TransferFailed();
        }
    }

    function mintBusd1(uint256 amountBusd1ToMint) public moreThanZero(amountBusd1ToMint) nonReentrant {
        s_Busd1Minted[msg.sender] += amountBusd1ToMint;

        _revertIfHealthFactorIsBroken(msg.sender);

        bool minted = i_busd1.mint(msg.sender, amountBusd1ToMint);
        if (!minted) {
            revert BUSD1Engine__MintFailed();
        }
    }

    function burnBusd1(uint256 amount) public moreThanZero(amount) {
        _burnBusd1(amount, msg.sender, msg.sender);
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    function _burnBusd1(uint256 amountBusd1ToBurn, address onBehalfOf, address busd1From) private {
        s_Busd1Minted[onBehalfOf] -= amountBusd1ToBurn;

        bool success = i_busd1.transferFrom(busd1From, address(this), amountBusd1ToBurn);
        if (!success) {
            revert BUSD1Engine__TransferFailed();
        }

        i_busd1.burn(amountBusd1ToBurn);
    }

    function liquidate(address collateral, address user, uint256 debtToCover)
        external
        moreThanZero(debtToCover)
        nonReentrant
    {
        uint256 startingUserHealthFactor = _healthFactor(user);

        if (startingUserHealthFactor >= MIN_HEALTH_FACTOR) {
            revert BUSD1Engine__HealthFactorOk();
        }

        uint256 tokenAmountFromDebtCovered = getTokenAmountFromUsd(collateral, debtToCover);
        uint256 bonusCollateral = (tokenAmountFromDebtCovered * LIQUIDATION_BONUS) / LIQUIDATION_PRECISION;
        uint256 totalCollateralRedeemed = tokenAmountFromDebtCovered + bonusCollateral;

        _redeemCollateral(collateral, totalCollateralRedeemed, user, msg.sender);
        _burnBusd1(debtToCover, user, msg.sender);

        uint256 endingUserHealthFactor = _healthFactor(user);

        if (endingUserHealthFactor <= startingUserHealthFactor) {
            revert BUSD1Engine__HealthFactorNotImproved();
        }

        _revertIfHealthFactorIsBroken(msg.sender);
    }

    /*//////////////////////////////////////////////////////////////
                   PRIVATE & INTERNAL VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _healthFactor(address user) private view returns (uint256) {
        (uint256 totalBusd1Minted, uint256 collateralValueInUsd) = _getAccountInformation(user);
        uint256 collateralAdjustedForThreshold = (collateralValueInUsd * LIQUIDATION_THRESHOLD) / LIQUIDATION_PRECISION;

        return (collateralAdjustedForThreshold * PRECISION) / totalBusd1Minted;
    }

    function _revertIfHealthFactorIsBroken(address user) internal view {
        uint256 userHealthFactor = _healthFactor(user);

        if (userHealthFactor < MIN_HEALTH_FACTOR) {
            revert BUSD1Engine__BreaksHealthFactor(userHealthFactor);
        }
    }

    function _getAccountInformation(address user)
        private
        view
        returns (uint256 totalBusd1Minted, uint256 collateralValueInUsd)
    {
        totalBusd1Minted = s_Busd1Minted[user];
        collateralValueInUsd = getAccountCollateralValue(user);
    }

    /*//////////////////////////////////////////////////////////////
                    PUBLIC & EXTERNAL VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function getAccountCollateralValue(address user) public view returns (uint256 totalCollateralValueInUsd) {
        for (uint256 i = 0; i < s_collateralTokens.length; i++) {
            address token = s_collateralTokens[i];
            uint256 amount = s_collateralDeposited[user][token];

            totalCollateralValueInUsd += getUsdValue(token, amount);
        }

        totalCollateralValueInUsd;
    }

    function getUsdValue(address token, uint256 amount) public view returns (uint256) {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);

        /**
         * uint80 roundId
         * int256 answer
         * uint256 startedAt
         * uint256 updatedAt
         * uint80 answeredInRound
         */
        (, int256 price,,,) = priceFeed.latestRoundData();

        /**
         * ETH price : 3000 USD
         * Formula:
         * ((3000 * 10^8) * 10^10 * 10^18) / 10^18
         */
        return ((uint256(price) * ADDITIONAL_FEED_PRECISION) * amount) / PRECISION;
    }

    function getTokenAmountFromUsd(address token, uint256 usdAmountInWei) public view returns (uint256) {
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        (, int256 price,,,) = priceFeed.latestRoundData();

        return (usdAmountInWei * PRECISION) / (uint256(price) * ADDITIONAL_FEED_PRECISION);
    }

    function getHealthFactor() external view {}
}
