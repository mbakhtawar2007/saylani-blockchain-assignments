// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {A06PaymentToken, A06MarketplaceNft, A06NftMarketplace} from "../../src/assignment06/A06NftMarketplace.sol";
import {IERC20Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";

contract A06NftMarketplaceTest is Test {
    A06PaymentToken internal token;
    A06NftMarketplace internal marketplace;
    A06MarketplaceNft internal nft;
    address internal deployer = makeAddr("deployer");
    address internal buyer = makeAddr("buyer");
    address internal secondBuyer = makeAddr("secondBuyer");

    event NftPurchased(address indexed buyer, uint256 indexed tokenId, uint256 price);

    function setUp() public {
        vm.startPrank(deployer);
        token = new A06PaymentToken("Bakhtawar Token", "BKT", 1000);
        marketplace = new A06NftMarketplace(address(token), "Mohenjo Seal", "SEAL");
        token.transfer(buyer, 20 ether);
        token.transfer(secondBuyer, 3 ether); // deliberately less than the 5-token price
        vm.stopPrank();
        nft = marketplace.nft();
    }

    function test_PriceIsFiveTokens() public view {
        assertEq(marketplace.PRICE(), 5 ether);
        assertEq(address(marketplace.paymentToken()), address(token));
    }

    /// The full assignment flow: approve 5 tokens, pay the marketplace,
    /// receive one newly minted NFT; then check payment and ownership.
    function test_ApproveFiveTokensPayAndReceiveMintedNft() public {
        // 1. Buyer approves exactly 5 ERC-20 tokens.
        vm.prank(buyer);
        token.approve(address(marketplace), 5 ether);
        assertEq(token.allowance(buyer, address(marketplace)), 5 ether);

        // 2. Buyer pays and receives the newly minted NFT (token ID 1).
        vm.expectEmit(true, true, false, true, address(marketplace));
        emit NftPurchased(buyer, 1, 5 ether);
        vm.prank(buyer);
        uint256 tokenId = marketplace.buy();
        assertEq(tokenId, 1);

        // 3. Check the payment: 5 tokens moved buyer -> marketplace,
        //    and the approval is fully consumed.
        assertEq(token.balanceOf(buyer), 15 ether);
        assertEq(token.balanceOf(address(marketplace)), 5 ether);
        assertEq(token.allowance(buyer, address(marketplace)), 0);

        // 4. Check the owner of the new token ID.
        assertEq(nft.ownerOf(tokenId), buyer);
        assertEq(nft.balanceOf(buyer), 1);
    }

    function test_SecondPurchaseMintsNextDistinctTokenId() public {
        vm.startPrank(buyer);
        token.approve(address(marketplace), 10 ether);
        uint256 firstId = marketplace.buy();
        uint256 secondId = marketplace.buy();
        vm.stopPrank();

        assertEq(firstId, 1);
        assertEq(secondId, 2);
        assertEq(nft.ownerOf(firstId), buyer);
        assertEq(nft.ownerOf(secondId), buyer);
        assertEq(token.balanceOf(address(marketplace)), 10 ether);
        assertEq(token.balanceOf(buyer), 10 ether);
    }

    function test_BuyWithoutApprovalRevertsAndMintsNothing() public {
        vm.prank(buyer); // no approve() call at all
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InsufficientAllowance.selector, address(marketplace), 0, 5 ether
            )
        );
        marketplace.buy();

        assertEq(token.balanceOf(buyer), 20 ether);
        assertEq(token.balanceOf(address(marketplace)), 0);
        assertEq(nft.balanceOf(buyer), 0);
        assertEq(nft.nextTokenId(), 1); // nothing was minted
    }

    function test_BuyWithApprovalBelowPriceReverts() public {
        vm.startPrank(buyer);
        token.approve(address(marketplace), 4 ether); // 1 token short
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InsufficientAllowance.selector, address(marketplace), 4 ether, 5 ether
            )
        );
        marketplace.buy();
        vm.stopPrank();

        assertEq(nft.balanceOf(buyer), 0);
        assertEq(token.balanceOf(address(marketplace)), 0);
    }

    function test_BuyWithInsufficientBalanceReverts() public {
        // secondBuyer approves 5 but only holds 3 tokens.
        vm.startPrank(secondBuyer);
        token.approve(address(marketplace), 5 ether);
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InsufficientBalance.selector, secondBuyer, 3 ether, 5 ether
            )
        );
        marketplace.buy();
        vm.stopPrank();

        assertEq(nft.balanceOf(secondBuyer), 0);
        assertEq(token.balanceOf(address(marketplace)), 0);
    }
}
