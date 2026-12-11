// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {
    A07Token,
    A07NftCollection,
    A07Marketplace,
    A07ProjectFactory
} from "../../src/assignment07/A07ProjectFactory.sol";

contract A07ProjectFactoryTest is Test {
    A07ProjectFactory internal factory;
    address internal alice = makeAddr("alice"); // creator 1
    address internal bob = makeAddr("bob"); // creator 2

    function setUp() public {
        factory = new A07ProjectFactory();
    }

    /// One transaction deploys token + NFT collection + marketplace, and the
    /// addresses are recorded against the creator.
    function test_CreateProjectDeploysAllThreeAndRecordsAddresses() public {
        vm.prank(alice);
        A07ProjectFactory.Project memory project =
            factory.createProject("Alice Token", "ALC", 1000, "Alice Seals", "ASEAL");

        // All three contracts exist at distinct, non-zero addresses.
        assertTrue(project.token != address(0));
        assertTrue(project.nftCollection != address(0));
        assertTrue(project.marketplace != address(0));
        assertTrue(project.token != project.nftCollection);
        assertTrue(project.token != project.marketplace);
        assertTrue(project.nftCollection != project.marketplace);
        assertEq(project.creator, alice);

        // The deployed contracts are the real thing, wired to each other.
        A07Token token = A07Token(project.token);
        A07NftCollection nft = A07NftCollection(project.nftCollection);
        A07Marketplace marketplace = A07Marketplace(project.marketplace);
        assertEq(token.name(), "Alice Token");
        assertEq(token.symbol(), "ALC");
        assertEq(token.balanceOf(alice), 1000 ether); // supply minted to creator
        assertEq(nft.name(), "Alice Seals");
        assertEq(address(marketplace.paymentToken()), project.token);
        assertEq(address(marketplace.nft()), project.nftCollection);
        assertEq(nft.minter(), project.marketplace); // marketplace may mint
        assertEq(nft.owner(), alice); // collection ownership handed to creator

        // Recorded so the creator can find it again.
        assertEq(factory.totalProjects(), 1);
        assertEq(factory.projectCountOf(alice), 1);
        A07ProjectFactory.Project[] memory mine = factory.getProjectsByCreator(alice);
        assertEq(mine.length, 1);
        assertEq(mine[0].token, project.token);
        assertEq(mine[0].nftCollection, project.nftCollection);
        assertEq(mine[0].marketplace, project.marketplace);
    }

    function test_EachCreatorFindsOnlyTheirOwnProjects() public {
        vm.prank(alice);
        factory.createProject("Alice Token", "ALC", 1000, "Alice Seals", "ASEAL");
        vm.prank(alice);
        factory.createProject("Alice Token Two", "ALC2", 500, "Alice Seals Two", "ASEAL2");
        vm.prank(bob);
        A07ProjectFactory.Project memory bobs =
            factory.createProject("Bob Token", "BOB", 100, "Bob Seals", "BSEAL");

        assertEq(factory.totalProjects(), 3);
        assertEq(factory.projectCountOf(alice), 2);
        assertEq(factory.projectCountOf(bob), 1);

        A07ProjectFactory.Project[] memory alices = factory.getProjectsByCreator(alice);
        assertEq(alices.length, 2);
        assertEq(alices[0].creator, alice);
        assertEq(alices[1].creator, alice);
        assertTrue(alices[0].token != alices[1].token); // separate deployments

        A07ProjectFactory.Project[] memory bobsProjects = factory.getProjectsByCreator(bob);
        assertEq(bobsProjects.length, 1);
        assertEq(bobsProjects[0].token, bobs.token);

        // An address that never created anything gets an empty list.
        assertEq(factory.getProjectsByCreator(makeAddr("nobody")).length, 0);
    }

    /// The factory-created project actually works end to end: the creator
    /// approves 5 of the new tokens and buys a newly minted NFT.
    function test_FactoryCreatedMarketplaceSellsNftForFiveTokens() public {
        vm.prank(alice);
        A07ProjectFactory.Project memory project =
            factory.createProject("Alice Token", "ALC", 1000, "Alice Seals", "ASEAL");
        A07Token token = A07Token(project.token);
        A07NftCollection nft = A07NftCollection(project.nftCollection);
        A07Marketplace marketplace = A07Marketplace(project.marketplace);

        vm.startPrank(alice);
        token.approve(project.marketplace, 5 ether);
        uint256 tokenId = marketplace.buy();
        vm.stopPrank();

        assertEq(tokenId, 1);
        assertEq(nft.ownerOf(tokenId), alice);
        assertEq(token.balanceOf(project.marketplace), 5 ether);
        assertEq(token.balanceOf(alice), 995 ether);
    }

    function test_OnlyMarketplaceCanMintFromFactoryCollection() public {
        vm.prank(alice);
        A07ProjectFactory.Project memory project =
            factory.createProject("Alice Token", "ALC", 1000, "Alice Seals", "ASEAL");
        A07NftCollection nft = A07NftCollection(project.nftCollection);

        // Even the collection owner cannot mint directly — only the
        // marketplace, after taking payment, can.
        vm.prank(alice);
        vm.expectRevert(A07NftCollection.A07NftCollection__NotMinter.selector);
        nft.mint(alice);
    }

    function test_CreateProjectWithEmptyNameReverts() public {
        vm.prank(alice);
        vm.expectRevert(A07ProjectFactory.A07ProjectFactory__EmptyName.selector);
        factory.createProject("", "ALC", 1000, "Alice Seals", "ASEAL");

        vm.prank(alice);
        vm.expectRevert(A07ProjectFactory.A07ProjectFactory__EmptyName.selector);
        factory.createProject("Alice Token", "ALC", 1000, "", "ASEAL");

        assertEq(factory.totalProjects(), 0);
    }
}
