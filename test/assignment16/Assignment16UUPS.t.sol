// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {CounterUUPSV1A16} from "../../src/assignment16/CounterUUPSV1A16.sol";
import {CounterUUPSV2A16} from "../../src/assignment16/CounterUUPSV2A16.sol";

contract Assignment16UUPSTest is Test {
    // ERC-1967 implementation slot: keccak256("eip1967.proxy.implementation") - 1
    bytes32 internal constant IMPLEMENTATION_SLOT =
        0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc;

    CounterUUPSV1A16 internal implementationV1;
    ERC1967Proxy internal proxy;
    CounterUUPSV1A16 internal counter; // V1 interface at the proxy address
    address internal owner = makeAddr("owner");
    address internal attacker = makeAddr("attacker");

    function setUp() public {
        implementationV1 = new CounterUUPSV1A16();
        bytes memory initData = abi.encodeCall(CounterUUPSV1A16.initialize, (10, owner));
        proxy = new ERC1967Proxy(address(implementationV1), initData);
        counter = CounterUUPSV1A16(address(proxy));
    }

    function _implementationOf(address proxy_) internal view returns (address) {
        return address(uint160(uint256(vm.load(proxy_, IMPLEMENTATION_SLOT))));
    }

    /// Initial value and owner are set through the proxy at deployment.
    function test_InitializedThroughProxy() public view {
        assertEq(counter.value(), 10);
        assertEq(counter.owner(), owner);
        assertEq(counter.version(), 1);
        assertEq(_implementationOf(address(proxy)), address(implementationV1));
    }

    /// State is written through the proxy address (proxy storage, V1 code).
    function test_SetValueThroughProxy() public {
        counter.setValue(42);
        counter.increment();
        assertEq(counter.value(), 43);

        // The bare implementation's own storage is untouched.
        assertEq(implementationV1.value(), 0);
    }

    /// Core upgrade flow: same proxy address, old value preserved, V2's new
    /// functions work, implementation slot now points at V2.
    function test_UpgradeToV2PreservesStateAndAddsFunctions() public {
        counter.setValue(42);
        address proxyAddress = address(proxy);

        CounterUUPSV2A16 implementationV2 = new CounterUUPSV2A16();
        vm.prank(owner);
        counter.upgradeToAndCall(address(implementationV2), "");

        // Same address, now spoken to through the V2 interface.
        CounterUUPSV2A16 counterV2 = CounterUUPSV2A16(proxyAddress);
        assertEq(address(counterV2), proxyAddress, "proxy address must not change");
        assertEq(counterV2.value(), 42, "value set under V1 must survive the upgrade");
        assertEq(counterV2.owner(), owner, "owner must survive the upgrade");
        assertEq(counterV2.version(), 2);
        assertEq(_implementationOf(proxyAddress), address(implementationV2));

        // New V2 functions operate on the preserved state.
        counterV2.incrementBy(8);
        assertEq(counterV2.value(), 50);
        counterV2.doubleValue();
        assertEq(counterV2.value(), 100);

        // Old V1 functions still work after the upgrade.
        counterV2.increment();
        assertEq(counterV2.value(), 101);
    }

    /// Only the owner may upgrade; anyone else reverts and nothing changes.
    function test_NonOwnerUpgradeReverts() public {
        CounterUUPSV2A16 implementationV2 = new CounterUUPSV2A16();

        vm.prank(attacker);
        vm.expectRevert(abi.encodeWithSelector(CounterUUPSV1A16.NotOwner.selector, attacker));
        counter.upgradeToAndCall(address(implementationV2), "");

        assertEq(counter.version(), 1, "still on V1 after rejected upgrade");
        assertEq(_implementationOf(address(proxy)), address(implementationV1));
    }

    /// The implementation contract itself cannot be initialized
    /// (_disableInitializers in its constructor).
    function test_DirectInitializeOnImplementationReverts() public {
        vm.expectRevert(); // Initializable.InvalidInitialization
        implementationV1.initialize(999, attacker);
    }

    /// The proxy cannot be initialized a second time either.
    function test_ReinitializeProxyReverts() public {
        vm.expectRevert(); // Initializable.InvalidInitialization
        counter.initialize(999, attacker);
        assertEq(counter.owner(), owner);
    }
}
