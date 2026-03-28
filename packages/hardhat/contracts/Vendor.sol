// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./YourToken.sol";

contract Vendor is Ownable {
    YourToken public yourToken;

    uint256 public constant tokensPerEth = 100;

    error InvalidEthAmount();
    error InsufficientVendorTokenBalance(uint256 available, uint256 required);
    error EthTransferFailed(address to, uint256 amountTowithdrawn);
    error InvalidTokenAmount();
    error InsufficientVendorEthBalance(uint256 available, uint256 required);

    event SellTokens(address indexed seller, uint256 amountOfTokens, uint256 amountOfETH);
    event BuyTokens(address indexed buyer, uint256 amountOfETH, uint256 amountOfTokens);

    constructor(address tokenAddress) Ownable(msg.sender) {
        yourToken = YourToken(tokenAddress);
    }

    function buyTokens() external payable {
        if (msg.value == 0) revert InvalidEthAmount();

        uint256 amountOfTokens = msg.value * tokensPerEth;
        uint256 vendorBalance = yourToken.balanceOf(address(this));

        if (vendorBalance < amountOfTokens) {
            revert InsufficientVendorTokenBalance(vendorBalance, amountOfTokens);
        }

        yourToken.transfer(msg.sender, amountOfTokens);

        emit BuyTokens(msg.sender, msg.value, amountOfTokens);
    }

    function withdraw() external onlyOwner {
        uint256 amountToWithdraw = address(this).balance;
        (bool success, ) = owner().call{value: amountToWithdraw}("");
        if (!success) {
            revert EthTransferFailed(owner(), amountToWithdraw);
        }
    }

    function sellTokens(uint256 amount) external {
        if (amount == 0) revert InvalidTokenAmount();

        uint256 amountOfETH = amount / tokensPerEth;
        uint256 vendorEthBalance = address(this).balance;
        if (vendorEthBalance < amountOfETH) revert InsufficientVendorEthBalance(vendorEthBalance, amountOfETH);

        yourToken.transferFrom(msg.sender, address(this), amount);

        (bool success,) = msg.sender.call{value: amountOfETH}("");
        if (!success) revert EthTransferFailed(msg.sender, amountOfETH);

        emit SellTokens(msg.sender, amount, amountOfETH);
    }
}