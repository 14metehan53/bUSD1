// SPDX-License-Identifier: MIT

pragma solidity ^0.8.39;

import {BUSD1} from "src/BUSD1.sol";
import {BUSD1Engine} from "src/BUSD1Engine.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {DeployBUSD1} from "script/DeployBUSD1.s.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {Test, console} from "forge-std/Test.sol";

contract BUSD1EngineTest is Test {
    DeployBUSD1 deployer;
    BUSD1Engine busd1Engine;
    BUSD1 busd1;

    HelperConfig config;
    address weth;
    address ethUsdPriceFeed;

    address public USER = makeAddr("user");

    uint256 public constant AMOUNT_COLLATERAL = 10 ether;
    uint256 public constant STARTING_ERC20_BALANCE = 10 ether;

    function setUp() public {
        deployer = new DeployBUSD1();
        (busd1, busd1Engine, config) = deployer.run();

        (ethUsdPriceFeed,, weth,,) = config.activeNetworkConfig();

        ERC20Mock(weth).mint(USER, STARTING_ERC20_BALANCE);
    }

    /*//////////////////////////////////////////////////////////////
                              PRICE TESTS
    //////////////////////////////////////////////////////////////*/
    function testGetUsdValue() public view {
        uint256 ethAmount = 15e18;
        uint256 expectedUsd = 30000e18;

        uint256 actualUsd = busd1Engine.getUsdValue(weth, ethAmount);

        assertEq(expectedUsd, actualUsd);
    }

    /*//////////////////////////////////////////////////////////////
                        DEPOSITCOLLATERAL TESTS
    //////////////////////////////////////////////////////////////*/
    function testRevertsIfCollateralZero() public {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(busd1), AMOUNT_COLLATERAL);

        vm.expectRevert(BUSD1Engine.BUSD1Engine__NeedsMoreThanZero.selector);
        busd1Engine.depositCollateral(weth, 0);
        vm.stopPrank();
    }
}
