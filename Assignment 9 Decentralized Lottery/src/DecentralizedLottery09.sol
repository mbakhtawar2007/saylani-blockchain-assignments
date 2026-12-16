// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {
    AutomationCompatibleInterface09,
    IVRFCoordinatorV2_09,
    IVRFConsumer09
} from "./ChainlinkInterfaces09.sol";

/// @title DecentralizedLottery09 — Assignment 9.
/// @notice Players pay an entry fee in (test) USDC. Chainlink Automation
///         (`checkUpkeep`/`performUpkeep`) starts the draw once the entry
///         period has ended; Chainlink VRF supplies the random word that
///         picks the winner; the whole pot is paid out and the next round
///         opens immediately.
contract DecentralizedLottery09 is AutomationCompatibleInterface09, IVRFConsumer09 {
    using SafeERC20 for IERC20;

    enum LotteryState {
        OPEN,
        CALCULATING
    }

    error Lottery09__NotOpen();
    error Lottery09__UpkeepNotNeeded(uint256 balance, uint256 players, uint256 state);
    error Lottery09__OnlyCoordinator();
    error Lottery09__TransferFailed();

    event LotteryEntered(address indexed player, uint256 indexed round);
    event RequestedWinner(uint256 indexed requestId, uint256 indexed round);
    event WinnerPicked(address indexed winner, uint256 amount, uint256 indexed round);

    IERC20 public immutable usdc;
    IVRFCoordinatorV2_09 public immutable coordinator;
    bytes32 public immutable keyHash;
    uint256 public immutable subscriptionId;
    uint32 public immutable callbackGasLimit;
    uint16 public constant REQUEST_CONFIRMATIONS = 3;
    uint32 public constant NUM_WORDS = 1;

    uint256 public immutable entryFee; // in USDC base units (6 decimals)
    uint256 public immutable interval; // seconds per round
    uint256 public lastTimestamp;
    uint256 public round;

    address[] public players;
    address public recentWinner;
    LotteryState public state;

    constructor(
        address usdc_,
        address coordinator_,
        bytes32 keyHash_,
        uint256 subscriptionId_,
        uint32 callbackGasLimit_,
        uint256 entryFee_,
        uint256 interval_
    ) {
        usdc = IERC20(usdc_);
        coordinator = IVRFCoordinatorV2_09(coordinator_);
        keyHash = keyHash_;
        subscriptionId = subscriptionId_;
        callbackGasLimit = callbackGasLimit_;
        entryFee = entryFee_;
        interval = interval_;
        lastTimestamp = block.timestamp;
        state = LotteryState.OPEN;
        round = 1;
    }

    /// @notice Enter the current round by paying the USDC entry fee.
    /// @dev Caller must `approve` this contract for at least `entryFee` first.
    function enterLottery() external {
        if (state != LotteryState.OPEN) revert Lottery09__NotOpen();
        players.push(msg.sender);
        emit LotteryEntered(msg.sender, round);
        usdc.safeTransferFrom(msg.sender, address(this), entryFee);
    }

    /// @notice Chainlink Automation: upkeep is needed when the entry period
    ///         has ended, the lottery is open, someone entered and the pot
    ///         is non-empty.
    function checkUpkeep(bytes calldata) external view override returns (bool upkeepNeeded, bytes memory) {
        bool timePassed = (block.timestamp - lastTimestamp) >= interval;
        bool isOpen = state == LotteryState.OPEN;
        bool hasPlayers = players.length > 0;
        bool hasBalance = usdc.balanceOf(address(this)) > 0;
        upkeepNeeded = timePassed && isOpen && hasPlayers && hasBalance;
        return (upkeepNeeded, "");
    }

    /// @notice Chainlink Automation: start the draw by requesting randomness
    ///         from Chainlink VRF. Entries close while CALCULATING.
    function performUpkeep(bytes calldata) external override {
        (bool upkeepNeeded,) = this.checkUpkeep("");
        if (!upkeepNeeded) {
            revert Lottery09__UpkeepNotNeeded(usdc.balanceOf(address(this)), players.length, uint256(state));
        }
        state = LotteryState.CALCULATING;
        uint256 requestId = coordinator.requestRandomWords(
            keyHash, subscriptionId, REQUEST_CONFIRMATIONS, callbackGasLimit, NUM_WORDS
        );
        emit RequestedWinner(requestId, round);
    }

    /// @notice VRF callback entry point; only the coordinator may call it.
    function rawFulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) external override {
        if (msg.sender != address(coordinator)) revert Lottery09__OnlyCoordinator();
        _fulfillRandomWords(requestId, randomWords);
    }

    function _fulfillRandomWords(uint256, uint256[] calldata randomWords) internal {
        uint256 winnerIndex = randomWords[0] % players.length;
        address winner = players[winnerIndex];
        uint256 amount = usdc.balanceOf(address(this));

        // Reset for the next round before paying out (checks-effects-interactions).
        recentWinner = winner;
        players = new address[](0);
        state = LotteryState.OPEN;
        lastTimestamp = block.timestamp;
        uint256 finishedRound = round;
        round += 1;

        emit WinnerPicked(winner, amount, finishedRound);
        usdc.safeTransfer(winner, amount);
    }

    function getPlayers() external view returns (address[] memory) {
        return players;
    }

    function getPot() external view returns (uint256) {
        return usdc.balanceOf(address(this));
    }
}
