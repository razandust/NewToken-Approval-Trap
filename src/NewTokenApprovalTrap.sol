// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ITrap} from "drosera-contracts/interfaces/ITrap.sol";

contract NewTokenApprovalTrap is ITrap {
    constructor() {}
    
    function collect() external view returns (bytes memory) {
        return abi.encode(
            1000000 * 10**18,
            2**256 - 1,
            7 days,
            block.timestamp
        );
    }
    
    function shouldRespond(bytes[] calldata data) external pure returns (bool, bytes memory) {
        if (data.length == 0) {
            return (false, "");
        }
        
        uint256 highAmountThreshold = 1000000 * 10**18;
        uint256 unlimitedThreshold = type(uint256).max;
        
        for (uint256 i = 0; i < data.length; i++) {
            if (data[i].length < 160) {
                continue;
            }
            
            (
                address owner,
                address spender,
                uint256 amount,
                address tokenContract,
                bool isContract
            ) = abi.decode(data[i], (address, address, uint256, address, bool));
            
            uint256 riskScore = 0;
            string memory riskType = "";
            
            if (amount >= unlimitedThreshold) {
                riskScore += 100;
                riskType = "UNLIMITED_APPROVAL";
            }
            else if (amount >= highAmountThreshold) {
                riskScore += 50;
                riskType = "HIGH_AMOUNT_APPROVAL";
            }
            
            if (!isContract) {
                riskScore += 70;
                if (bytes(riskType).length > 0) {
                    riskType = string(abi.encodePacked(riskType, "_TO_EOA"));
                } else {
                    riskType = "APPROVAL_TO_EOA";
                }
            }
            
            if (spender == address(0) || spender == 0x000000000000000000000000000000000000dEaD) {
                riskScore += 90;
                riskType = "DEAD_ADDRESS_APPROVAL";
            }
            else if (uint160(spender) < uint160(0x1000000000000000000000000000000000000000)) {
                riskScore += 80;
                riskType = "VANITY_ADDRESS_LEADING_ZEROS";
            }
            else if (uint160(spender) % 0x10000 == 0) {
                riskScore += 60;
                riskType = "VANITY_ADDRESS_TRAILING_ZEROS";
            }
            else {
                uint160 addrInt = uint160(spender);
                if (addrInt > 0) {
                    uint8 firstNibble = uint8(addrInt >> 156);
                    bool allSame = true;
                    
                    for (uint256 j = 1; j < 40 && allSame; j++) {
                        uint8 nibble = uint8((addrInt >> (156 - j * 4)) & 0xF);
                        if (nibble != firstNibble) {
                            allSame = false;
                        }
                    }
                    
                    if (allSame && firstNibble != 0) {
                        riskScore += 85;
                        riskType = "REPEATING_PATTERN_ADDRESS";
                    }
                }
            }
            
            if (owner == spender) {
                riskScore += 40;
                if (bytes(riskType).length > 0) {
                    riskType = string(abi.encodePacked(riskType, "_SELF"));
                } else {
                    riskType = "SELF_APPROVAL";
                }
            }
            
            if (tokenContract == address(0)) {
                riskScore += 95;
                riskType = "NULL_TOKEN_CONTRACT";
            }
            else if (tokenContract == spender) {
                riskScore += 75;
                if (bytes(riskType).length > 0) {
                    riskType = string(abi.encodePacked(riskType, "_HONEYPOT"));
                } else {
                    riskType = "HONEYPOT_APPROVAL";
                }
            }
            
            if (riskScore >= 60) {
                bytes memory alertData = abi.encode(
                    riskType,
                    owner,
                    spender,
                    amount,
                    tokenContract,
                    riskScore
                );
                return (true, alertData);
            }
        }
        
        return (false, "");
    }
}