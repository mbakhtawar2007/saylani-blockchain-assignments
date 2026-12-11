// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {A20BridgeToken} from "../../src/assignment20/A20BridgeToken.sol";
import {A20MockCCIPRouter} from "../../src/assignment20/A20MockCCIPRouter.sol";
import {A20CCIPSender} from "../../src/assignment20/A20CCIPSender.sol";
import {A20CCIPReceiver} from "../../src/assignment20/A20CCIPReceiver.sol";
import {A20Client} from "../../src/assignment20/interfaces/A20CCIPInterfaces.sol";

contract A20CCIPBridgeTest is Test {
    // Mock chain selectors for the two simulated chains (NOT real CCIP selectors).
    uint64 constant SOURCE_SELECTOR = 1001;
    uint64 constant DEST_SELECTOR = 2002;

    A20BridgeToken sourceToken;
    A20BridgeToken destToken;
    A20MockCCIPRouter router;
    A20CCIPSender sender;
    A20CCIPReceiver receiver;

    address user = makeAddr("user");
    address recipient = makeAddr("recipient");

    function setUp() public {
        sourceToken = new A20BridgeToken("Source Token", "SRC");
        destToken = new A20BridgeToken("Dest Token", "DST");
        router = new A20MockCCIPRouter(SOURCE_SELECTOR);
        receiver = new A20CCIPReceiver(address(router), address(destToken));
        sender = new A20CCIPSender(address(router), address(sourceToken), DEST_SELECTOR, address(receiver));

        router.setDestination(DEST_SELECTOR, address(receiver), address(destToken));
        sourceToken.setBurner(address(router), true); // router burns on source
        destToken.setMinter(address(receiver), true); // receiver mints on destination
        sourceToken.setMinter(address(this), true);
        sourceToken.mint(user, 1000e18);
        vm.deal(user, 10 ether);
    }

    function _send(uint256 amount) internal returns (bytes32 messageId) {
        uint256 fee = sender.quoteFee(recipient, amount);
        vm.startPrank(user);
        sourceToken.approve(address(sender), amount);
        messageId = sender.sendTokens{value: fee}(recipient, amount);
        vm.stopPrank();
    }

    function testSendBurnsOnSourceAndMintsOnDestination() public {
        bytes32 messageId = _send(250e18);

        assertTrue(messageId != bytes32(0));
        assertEq(sourceToken.balanceOf(user), 750e18);
        assertEq(sourceToken.totalSupply(), 750e18); // burned on source
        assertEq(destToken.balanceOf(recipient), 250e18); // minted on destination
        assertEq(destToken.totalSupply(), 250e18);
    }

    function testTransferTraceableByMessageId() public {
        bytes32 messageId = _send(250e18);

        // Source side record
        assertEq(sender.lastMessageId(), messageId);
        (address sentTo, uint256 sentAmount, uint256 feePaid) = sender.sentMessages(messageId);
        assertEq(sentTo, recipient);
        assertEq(sentAmount, 250e18);
        assertEq(feePaid, router.MOCK_FEE());

        // Router (CCIP network stand-in) record
        (address msgSender, uint64 destSelector, address msgRecipient, uint256 msgAmount, bool delivered) =
            router.messages(messageId);
        assertEq(msgSender, address(sender));
        assertEq(destSelector, DEST_SELECTOR);
        assertEq(msgRecipient, recipient);
        assertEq(msgAmount, 250e18);
        assertTrue(delivered);

        // Destination side record, same messageId
        assertTrue(receiver.processedMessages(messageId));
        (address recvTo, uint256 recvAmount, uint64 srcSelector) = receiver.receivedMessages(messageId);
        assertEq(recvTo, recipient);
        assertEq(recvAmount, 250e18);
        assertEq(srcSelector, SOURCE_SELECTOR);
    }

    function testFeeQuotedAndCollected() public {
        uint256 fee = sender.quoteFee(recipient, 10e18);
        assertEq(fee, 0.001 ether);
        uint256 routerEthBefore = address(router).balance;
        _send(10e18);
        assertEq(address(router).balance - routerEthBefore, fee);
    }

    function testExcessFeeRefunded() public {
        uint256 fee = sender.quoteFee(recipient, 10e18);
        uint256 userEthBefore = user.balance;
        vm.startPrank(user);
        sourceToken.approve(address(sender), 10e18);
        sender.sendTokens{value: fee + 1 ether}(recipient, 10e18);
        vm.stopPrank();
        assertEq(userEthBefore - user.balance, fee); // only the fee was kept
    }

    function testInsufficientFeeReverts() public {
        vm.startPrank(user);
        sourceToken.approve(address(sender), 10e18);
        vm.expectRevert();
        sender.sendTokens{value: 0}(recipient, 10e18);
        vm.stopPrank();
        assertEq(destToken.balanceOf(recipient), 0);
    }

    function testOnlyRouterCanCallCcipReceive() public {
        A20Client.EVMTokenAmount[] memory amounts = new A20Client.EVMTokenAmount[](1);
        amounts[0] = A20Client.EVMTokenAmount({token: address(destToken), amount: 1e18});
        A20Client.Any2EVMMessage memory message = A20Client.Any2EVMMessage({
            messageId: keccak256("fake"),
            sourceChainSelector: SOURCE_SELECTOR,
            sender: abi.encode(address(sender)),
            data: abi.encode(recipient),
            destTokenAmounts: amounts
        });
        vm.prank(user);
        vm.expectRevert(A20CCIPReceiver.A20Receiver__OnlyRouter.selector);
        receiver.ccipReceive(message);
        assertEq(destToken.balanceOf(recipient), 0);
    }

    function testUnsupportedChainReverts() public {
        A20CCIPSender badSender =
            new A20CCIPSender(address(router), address(sourceToken), 9999, address(receiver));
        vm.expectRevert(
            abi.encodeWithSelector(A20MockCCIPRouter.A20Router__UnsupportedChain.selector, uint64(9999))
        );
        badSender.quoteFee(recipient, 1e18);
    }

    function testMultipleSendsGetDistinctMessageIds() public {
        bytes32 first = _send(100e18);
        bytes32 second = _send(100e18);
        assertTrue(first != second);
        assertEq(destToken.balanceOf(recipient), 200e18);
        assertEq(sourceToken.balanceOf(user), 800e18);
    }
}
