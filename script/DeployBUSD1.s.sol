// SPDX-License-Identifier: MIT

pragma solidity ^0.8.39;

import {Script} from "forge-std/Script.sol";
import {BUSD1} from "src/BUSD1.sol";
import {BUSD1Engine} from "src/BUSD1Engine.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";

contract DeployBUSD1 is Script {
    address[] public tokenAddresses;
    address[] public priceFeedAddresses;

    function run() external returns (BUSD1, BUSD1Engine, HelperConfig) {
        HelperConfig config = new HelperConfig();

        (address wethUsdPriceFeed, address wbtcUsdPriceFeed, address weth, address wbtc, address deployer) =
            config.activeNetworkConfig();

        tokenAddresses = [weth, wbtc];
        priceFeedAddresses = [wethUsdPriceFeed, wbtcUsdPriceFeed];

        vm.startBroadcast(deployer);
        BUSD1 busd1 = new BUSD1();
        BUSD1Engine engine = new BUSD1Engine(tokenAddresses, priceFeedAddresses, address(busd1));

        busd1.transferOwnership(address(engine));
        vm.stopBroadcast();

        return (busd1, engine, config);
    }
}
