// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IResponse {
    function handleResponse(bool shouldTrigger, bytes memory responseData) external;
}

contract ApprovalResponseTrap is IResponse {
    event HighRiskApproval(
        string riskType,
        address indexed owner,
        address indexed spender,
        uint256 amount,
        address indexed tokenContract,
        uint256 riskScore,
        uint256 timestamp
    );

    event SafeApproval(
        address indexed owner,
        uint256 timestamp
    );

    uint256 public totalHighRiskAlerts;
    uint256 public totalSafeApprovals;
    mapping(string => uint256) public riskTypeCounter;

    constructor() {
        totalHighRiskAlerts = 0;
        totalSafeApprovals = 0;
    }

    function handleResponse(bool shouldTrigger, bytes memory responseData) external {
        if (shouldTrigger) {
            (
                string memory riskType,
                address owner,
                address spender,
                uint256 amount,
                address tokenContract,
                uint256 riskScore,
                uint256 timestamp
            ) = abi.decode(
                responseData,
                (string, address, address, uint256, address, uint256, uint256)
            );

            emit HighRiskApproval(
                riskType,
                owner,
                spender,
                amount,
                tokenContract,
                riskScore,
                timestamp
            );

            totalHighRiskAlerts++;
            riskTypeCounter[riskType]++;
        } else {
            emit SafeApproval(msg.sender, block.timestamp);
            totalSafeApprovals++;
        }
    }
}
