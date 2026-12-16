// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title Escrow
/// @notice The buyer locks ETH in this contract for the seller.
///         When the buyer is happy, he releases the ETH to the seller.
///         Before release, the buyer can also take his ETH back with refund().
contract Escrow {
    address public buyer;
    address public seller;
    uint256 public amount;
    bool public completed;

    event Released(address seller, uint256 amount);
    event Refunded(address buyer, uint256 amount);

    /// @notice The buyer deploys the contract and sends the ETH with it.
    /// @param _seller The address that will receive the ETH on release.
    constructor(address _seller) payable {
        require(_seller != address(0), "Seller address is zero");
        require(msg.value > 0, "Send some ETH");

        buyer = msg.sender;
        seller = _seller;
        amount = msg.value;
    }

    /// @notice Buyer releases the locked ETH to the seller.
    function release() public {
        require(msg.sender == buyer, "Only buyer can release");
        require(!completed, "Already completed");

        completed = true;
        payable(seller).transfer(amount);
        emit Released(seller, amount);
    }

    /// @notice Buyer takes his ETH back before release.
    function refund() public {
        require(msg.sender == buyer, "Only buyer can refund");
        require(!completed, "Already completed");

        completed = true;
        payable(buyer).transfer(amount);
        emit Refunded(buyer, amount);
    }
}
