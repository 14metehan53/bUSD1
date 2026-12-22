// SPDX-License-Identifier: MIT

pragma solidity ^0.8.39;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token//ERC20/IERC20.sol";
import {BUSD1} from "src/BUSD1.sol";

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

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    mapping(address token => address priceFeed) private s_priceFeeds;
    mapping(address user => mapping(address token => uint256 amount)) private s_collateralDeposited;
    BUSD1 private immutable i_busd1;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event CollateralDeposited(address indexed user, address indexed token, uint256 indexed amount);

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
            s_priceFeeds[tokenAddresses[i]] = priceFeedAddresses[i];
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
        external
        isAllowedToken(tokenCollateralAddress)
        moreThanZero(amountCollateral)
        nonReentrant
    {
        // msg.sender (user) -> wETH -> 1.20 wETH
        s_collateralDeposited[msg.sender][tokenCollateralAddress] += amountCollateral;
        emit CollateralDeposited(msg.sender, tokenCollateralAddress, amountCollateral);

        bool success = IERC20(tokenCollateralAddress).transferFrom(msg.sender, address(this), amountCollateral);
        if (!success) {
            revert BUSD1Engine__TransferFailed();
        }
    }

    function redeemCollateralForBusd1() external {}

    function redeemCollateral() external {}

    function mintBusd1() external {}

    function burnBusd1() external {}

    function liquidate() external {}

    function getHealthFactor() external view {}
}
