// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./IAggregatorV3.sol";

contract PriceFeedConsumer {
    IAggregatorV3 internal priceFeed;
    
    // Events
    event PriceUpdated(uint256 price, uint256 timestamp, uint80 roundId);
    event StalePriceWarning(uint256 lastUpdateTime, uint256 staleThreshold);
    
    // Configuration
    uint256 private stalePriceThreshold = 1 hours; // 1 hour
    
    constructor(address _priceFeedAddress) {
        priceFeed = IAggregatorV3(_priceFeedAddress);
    }
    
    /**
     * @dev Returns the latest price from Chainlink price feed
     * @return price in USD with 8 decimals
     */
    function getLatestPrice() external view returns (uint256) {
        (
            /*uint80 roundID*/,
            int price,
            /*uint256 startedAt*/,
            uint256 timestamp,
            /*uint80 answeredInRound*/
        ) = priceFeed.latestRoundData();
        
        // Check if price is stale
        require(timestamp + stalePriceThreshold >= block.timestamp, "Price feed data is stale");
        
        // Chainlink ETH/USD price has 8 decimals
        return uint256(price);
    }
    
    /**
     * @dev Returns the latest price with detailed information
     * @return price in USD with 8 decimals
     * @return timestamp of the price update
     * @return roundId of the price round
     */
    function getLatestPriceWithDetails() external returns (
        uint256 price,
        uint256 timestamp,
        uint80 roundId
    ) {
        int256 priceInt;
        uint256 startedAt;
        uint80 answeredInRound;
        
        (
            roundId,
            priceInt,
            startedAt,
            timestamp,
            answeredInRound
        ) = priceFeed.latestRoundData();
        
        require(timestamp + stalePriceThreshold >= block.timestamp, "Price feed data is stale");
        
        price = uint256(priceInt);
        
        emit PriceUpdated(price, timestamp, roundId);
    }
    
    /**
     * @dev Returns the latest price with detailed information (view version)
     * @return price in USD with 8 decimals
     * @return timestamp of the price update
     * @return roundId of the price round
     */
    function getLatestPriceWithDetailsView() external view returns (
        uint256 price,
        uint256 timestamp,
        uint80 roundId
    ) {
        int256 priceInt;
        uint256 startedAt;
        uint80 answeredInRound;
        
        (
            roundId,
            priceInt,
            startedAt,
            timestamp,
            answeredInRound
        ) = priceFeed.latestRoundData();
        
        require(timestamp + stalePriceThreshold >= block.timestamp, "Price feed data is stale");
        
        price = uint256(priceInt);
    }
    
    /**
     * @dev Checks if the price feed is stale (view version)
     * @return isStale true if price is stale
     * @return lastUpdateTime timestamp of last price update
     */
    function isPriceStaleView() external view returns (bool isStale, uint256 lastUpdateTime) {
        (, , , lastUpdateTime, ) = priceFeed.latestRoundData();
        isStale = (lastUpdateTime + stalePriceThreshold < block.timestamp);
    }
    
    /**
     * @dev Returns price with decimals information
     * @return price in USD
     * @return decimals number of decimals
     */
    function getPriceAndDecimals() external view returns (uint256 price, uint8 decimals) {
        decimals = priceFeed.decimals();
        (, int priceInt, , , ) = priceFeed.latestRoundData();
        price = uint256(priceInt);
    }
    
    /**
     * @dev Checks if the price feed is stale
     * @return isStale true if price is stale
     * @return lastUpdateTime timestamp of last price update
     */
    function isPriceStale() external returns (bool isStale, uint256 lastUpdateTime) {
        (, , , lastUpdateTime, ) = priceFeed.latestRoundData();
        isStale = (lastUpdateTime + stalePriceThreshold < block.timestamp);
        
        if (isStale) {
            emit StalePriceWarning(lastUpdateTime, stalePriceThreshold);
        }
    }
    
    /**
     * @dev Gets historical price data for a specific round
     * @param roundId The round ID to query
     * @return price in USD with 8 decimals
     * @return timestamp of the price update
     */
    function getHistoricalPrice(uint80 roundId) external view returns (uint256 price, uint256 timestamp) {
        uint80 roundID;
        int256 priceInt;
        uint256 startedAt;
        uint80 answeredInRound;
        
        (
            roundID,
            priceInt,
            startedAt,
            timestamp,
            answeredInRound
        ) = priceFeed.getRoundData(roundId);
        
        price = uint256(priceInt);
    }
    
    /**
     * @dev Sets the stale price threshold (only owner)
     * @param _staleThreshold new threshold in seconds
     */
    function setStalePriceThreshold(uint256 _staleThreshold) external {
        // In a real implementation, add onlyOwner modifier
        stalePriceThreshold = _staleThreshold;
    }
    
    /**
     * @dev Gets the current stale price threshold
     * @return threshold in seconds
     */
    function getStalePriceThreshold() external view returns (uint256) {
        return stalePriceThreshold;
    }
    
    /**
     * @dev Gets price feed description
     * @return description of the price feed
     */
    function getDescription() external view returns (string memory) {
        return priceFeed.description();
    }
    
    /**
     * @dev Gets price feed version
     * @return version of the price feed
     */
    function getVersion() external view returns (uint256) {
        return priceFeed.version();
    }
}
