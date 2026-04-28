// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./IAggregatorV3.sol";

contract MockAggregator is IAggregatorV3 {
    int256 private _price;
    uint8 private _decimals;
    string private _description;
    uint256 private _version;
    uint80 private _roundId;
    uint256 private _startedAt;
    uint256 private _timestamp;
    
    // Store historical prices
    mapping(uint80 => int256) private _roundPrices;
    mapping(uint80 => uint256) private _roundTimestamps;
    
    constructor(
        int256 initialPrice,
        uint8 decimals_,
        string memory description_
    ) {
        _price = initialPrice;
        _decimals = decimals_;
        _description = description_;
        _version = 1;
        _roundId = 1;
        _startedAt = block.timestamp;
        _timestamp = block.timestamp;
        
        // Store initial round data
        _roundPrices[1] = initialPrice;
        _roundTimestamps[1] = block.timestamp;
    }
    
    function decimals() external view override returns (uint8) {
        return _decimals;
    }
    
    function description() external view override returns (string memory) {
        return _description;
    }
    
    function version() external view override returns (uint256) {
        return _version;
    }
    
    function latestRoundData()
        external
        view
        override
        returns (
            uint80 roundId,
            int256 answer,
            uint256 startedAt,
            uint256 updatedAt,
            uint80 answeredInRound
        )
    {
        return (_roundId, _price, _startedAt, _timestamp, _roundId);
    }
    
    function getRoundData(uint80 _round)
        external
        view
        override
        returns (
            uint80 roundId,
            int256 answer,
            uint256 startedAt,
            uint256 updatedAt,
            uint80 answeredInRound
        )
    {
        require(_round > 0 && _round <= _roundId, "Round not found");
        return (_round, _roundPrices[_round], _startedAt, _roundTimestamps[_round], _round);
    }
    
    // Mock functions for testing
    function setPrice(int256 newPrice) external {
        _roundId++;
        _price = newPrice;
        _timestamp = block.timestamp;
        
        // Store new round data
        _roundPrices[_roundId] = newPrice;
        _roundTimestamps[_roundId] = block.timestamp;
    }
    
    function setDecimals(uint8 newDecimals) external {
        _decimals = newDecimals;
    }
    
    function setDescription(string memory newDescription) external {
        _description = newDescription;
    }
    
    function setTimestamp(uint256 newTimestamp) external {
        _timestamp = newTimestamp;
    }
    
    function setStartedAt(uint256 newStartedAt) external {
        _startedAt = newStartedAt;
    }
    
    function setRoundId(uint80 newRoundId) external {
        _roundId = newRoundId;
    }
    
    function getPrice() external view returns (int256) {
        return _price;
    }
    
    function getTimestamp() external view returns (uint256) {
        return _timestamp;
    }
    
    function getRoundId() external view returns (uint80) {
        return _roundId;
    }
}
