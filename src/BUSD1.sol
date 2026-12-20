// SPDX-License-Identifier: MIT

pragma solidity ^0.8.39;

import {ERC20, ERC20Burnable} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title  bUSD1
 * @author 14metehan53
 * @notice This is the contract meant to be governed by bUSD1Engine.
 */
contract BUSD1 is ERC20Burnable, Ownable {
    error BUSD1__AmountMustBeMoreThanZero();
    error BUSD1__BurnAmountExceedsBalance();
    error BUSD1__NotZeroAddress();

    constructor() ERC20("Backed USD One", "bUSD1") Ownable(msg.sender) {}

    function burn(uint256 _amount) public override onlyOwner {
        uint256 balance = balanceOf(msg.sender);

        if (_amount <= 0) {
            revert BUSD1__AmountMustBeMoreThanZero();
        }

        if (balance < _amount) {
            revert BUSD1__BurnAmountExceedsBalance();
        }

        super.burn(_amount);
    }

    function mint(address _to, uint256 _amount) external onlyOwner returns (bool) {
        if (_to == address(0)) {
            revert BUSD1__NotZeroAddress();
        }

        if (_amount <= 0) {
            revert BUSD1__AmountMustBeMoreThanZero();
        }

        _mint(_to, _amount);
        return true;
    }
}
