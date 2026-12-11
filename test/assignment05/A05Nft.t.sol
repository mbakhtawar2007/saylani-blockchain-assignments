// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {A05Nft} from "../../src/assignment05/A05Nft.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IERC721Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";

contract A05NftTest is Test {
    A05Nft internal nft;
    address internal owner = makeAddr("owner");
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");

    event NftMinted(address indexed to, uint256 indexed tokenId);

    function setUp() public {
        nft = new A05Nft("Mohenjo Seal", "SEAL", owner);
    }

    function test_MintTwoNftsWithDistinctTokenIds() public {
        vm.startPrank(owner);
        vm.expectEmit(true, true, false, true, address(nft));
        emit NftMinted(alice, 1);
        uint256 firstId = nft.mint(alice);
        uint256 secondId = nft.mint(alice);
        vm.stopPrank();

        assertEq(firstId, 1);
        assertEq(secondId, 2);
        assertTrue(firstId != secondId);
        assertEq(nft.ownerOf(firstId), alice);
        assertEq(nft.ownerOf(secondId), alice);
        assertEq(nft.balanceOf(alice), 2);
        assertEq(nft.nextTokenId(), 3);
    }

    function test_TransferOneNftAndOwnerOfShowsNewOwner() public {
        vm.startPrank(owner);
        uint256 firstId = nft.mint(alice);
        uint256 secondId = nft.mint(alice);
        vm.stopPrank();

        // Alice transfers only the first NFT to bob.
        vm.prank(alice);
        nft.transferFrom(alice, bob, firstId);

        assertEq(nft.ownerOf(firstId), bob); // transferred token: bob
        assertEq(nft.ownerOf(secondId), alice); // untouched token: still alice
        assertEq(nft.balanceOf(alice), 1);
        assertEq(nft.balanceOf(bob), 1);
    }

    function test_NonOwnerCannotMint() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, alice));
        nft.mint(alice);
    }

    function test_CannotTransferSomeoneElsesNft() public {
        vm.prank(owner);
        uint256 tokenId = nft.mint(alice);

        // Bob does not own it and has no approval, so the transfer reverts.
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(IERC721Errors.ERC721InsufficientApproval.selector, bob, tokenId)
        );
        nft.transferFrom(alice, bob, tokenId);

        assertEq(nft.ownerOf(tokenId), alice);
    }

    function test_OwnerOfNonexistentTokenReverts() public {
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721NonexistentToken.selector, 999));
        nft.ownerOf(999);
    }
}
