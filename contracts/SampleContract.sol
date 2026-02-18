// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title SampleContract
 * @dev Example contract - replace this with your actual contracts
 * @notice This is a placeholder contract to demonstrate the project structure
 */
contract SampleContract {
    /// @dev Emitted when the stored value is updated
    event ValueChanged(uint256 indexed oldValue, uint256 indexed newValue, address indexed updatedBy);

    /// @dev Custom error for unauthorized access
    error Unauthorized(address caller);
    
    /// @dev Custom error for invalid value
    error InvalidValue(uint256 value);

    address public owner;
    uint256 public value;

    modifier onlyOwner() {
        if (msg.sender != owner) revert Unauthorized(msg.sender);
        _;
    }

    constructor(uint256 _initialValue) {
        owner = msg.sender;
        value = _initialValue;
    }

    /**
     * @notice Updates the stored value
     * @dev Only the owner can call this function
     * @param _newValue The new value to store (must be greater than 0)
     */
    function setValue(uint256 _newValue) external onlyOwner {
        if (_newValue == 0) revert InvalidValue(_newValue);
        
        uint256 oldValue = value;
        value = _newValue;
        
        emit ValueChanged(oldValue, _newValue, msg.sender);
    }

    /**
     * @notice Retrieves the current stored value
     * @return The current value
     */
    function getValue() external view returns (uint256) {
        return value;
    }
}
