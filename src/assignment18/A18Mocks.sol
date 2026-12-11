// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {A18AggregatorV3Interface} from "./A18AggregatorV3Interface.sol";

/// @notice Mock WETH used as collateral in tests/local runs. Anyone can mint — test only.
contract A18MockWETH is ERC20 {
    constructor() ERC20("Mock Wrapped Ether", "WETH") {}

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

/// @notice Mock Chainlink price feed. Answer has 8 decimals, like real ETH/USD feeds.
contract A18MockV3Aggregator is A18AggregatorV3Interface {
    uint8 public immutable override decimals;
    int256 private s_answer;
    uint80 private s_roundId;

    constructor(uint8 _decimals, int256 _initialAnswer) {
        decimals = _decimals;
        s_answer = _initialAnswer;
        s_roundId = 1;
    }

    function updateAnswer(int256 _answer) external {
        s_answer = _answer;
        s_roundId++;
    }

    function description() external pure override returns (string memory) {
        return "Mock ETH / USD";
    }

    function version() external pure override returns (uint256) {
        return 1;
    }

    function getRoundData(uint80)
        external
        view
        override
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)
    {
        return (s_roundId, s_answer, block.timestamp, block.timestamp, s_roundId);
    }

    function latestRoundData()
        external
        view
        override
        returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)
    {
        return (s_roundId, s_answer, block.timestamp, block.timestamp, s_roundId);
    }
}
