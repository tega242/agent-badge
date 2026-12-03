// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/// @title AgentBadge — free commemorative NFT for Agent ID holders
/// @notice Agent ID Hackathon entry (Binance Wallet x BNB Chain, Nov–Dec 2026).
///
/// CONCEPT
/// A free commemorative badge that only Agent ID holders can claim, once per
/// wallet. Agent ID is the access control: this contract checks Agent ID
/// ownership on-chain (balanceOf > 0 on the SPACE ID Agent ID contract,
/// 0x60b9262456de011f7d15a54cdd8c48baaa8b022f, ERC-721, non-transferable).
/// Claiming costs the user gas only — there is no payment, no allowlist,
/// no signature, no off-chain step.
///
/// DESIGN / DISCLOSED PERMISSIONS
/// - There is NO owner role at all: no owner, no pause, no upgradeability,
///   no owner-only minting, no withdraw function. Once deployed the rules
///   cannot change. The deployer keeps zero privileges.
/// - Badges are soulbound: transferFrom / safeTransferFrom / approve all
///   revert. A badge stays with the wallet that claimed it, like the
///   Agent ID itself.
/// - Metadata is fully on-chain: tokenURI returns a base64 data URI with
///   JSON + an inline SVG image. No external URL, no IPFS, no server.
/// - Supply is capped at 10,000. tokenId = totalSupply + 1, starting at 1.
///
/// COST
/// Hand-rolled minimal ERC-721 (no OpenZeppelin) to keep deployment as
/// cheap as possible for a low-BNB deployer wallet. Optimizer runs=1.
interface IAgentId {
    function balanceOf(address account) external view returns (uint256);
}

/// @dev Minimal base64 encoder (assembly, OpenZeppelin-style).
library Base64 {
    string internal constant _TABLE =
        "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

    function encode(bytes memory data) internal pure returns (string memory) {
        if (data.length == 0) return "";

        string memory table = _TABLE;
        uint256 encodedLen = 4 * ((data.length + 2) / 3);
        string memory result = new string(encodedLen + 32);

        assembly {
            let tablePtr := add(table, 1)
            let resultPtr := add(result, 32)
            for {
                let i := 0
            } lt(i, mload(data)) {
                i := add(i, 3)
            } {
                // The 3 bytes must sit in the LOW 24 bits for the
                // shr(18/12/6/0) splits below, so shift the loaded word down.
                let input := shr(232, mload(add(data, add(32, i))))
                mstore8(
                    resultPtr,
                    mload(add(tablePtr, and(shr(18, input), 0x3F)))
                )
                resultPtr := add(resultPtr, 1)
                mstore8(
                    resultPtr,
                    mload(add(tablePtr, and(shr(12, input), 0x3F)))
                )
                resultPtr := add(resultPtr, 1)
                mstore8(
                    resultPtr,
                    mload(add(tablePtr, and(shr(6, input), 0x3F)))
                )
                resultPtr := add(resultPtr, 1)
                mstore8(resultPtr, mload(add(tablePtr, and(input, 0x3F))))
                resultPtr := add(resultPtr, 1)
            }
            switch mod(mload(data), 3)
            case 1 {
                mstore(sub(resultPtr, 2), shl(240, 0x3d3d))
            }
            case 2 {
                mstore(sub(resultPtr, 1), shl(248, 0x3d))
            }
            mstore(result, encodedLen)
        }
        return result;
    }
}

contract AgentBadge {
    string public constant name = "AgentBadge";
    string public constant symbol = "AGBD";
    uint256 public constant MAX_SUPPLY = 10000;

    /// @dev SPACE ID Agent ID contract on BNB Chain.
    address public immutable AGENT_ID;

    uint256 public totalSupply;
    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(address => bool) public claimed;

    event Transfer(
        address indexed from,
        address indexed to,
        uint256 indexed tokenId
    );

    error NotAgentIdHolder();
    error AlreadyClaimed();
    error MaxSupplyReached();
    error NonexistentToken();
    error Soulbound();
    error ZeroAddress();

    constructor(address agentId_) {
        if (agentId_ == address(0)) revert ZeroAddress();
        AGENT_ID = agentId_;
    }

    /// @notice True if `account` holds an Agent ID.
    function isAgentIdHolder(address account) public view returns (bool) {
        return IAgentId(AGENT_ID).balanceOf(account) > 0;
    }

    /// @notice Claim your one free badge. Gas only, no payment.
    /// @dev Non-payable: sending BNB reverts automatically.
    function claim() external {
        if (!isAgentIdHolder(msg.sender)) revert NotAgentIdHolder();
        if (claimed[msg.sender]) revert AlreadyClaimed();
        if (totalSupply >= MAX_SUPPLY) revert MaxSupplyReached();
        totalSupply += 1;
        uint256 tokenId = totalSupply;
        claimed[msg.sender] = true;
        _owners[tokenId] = msg.sender;
        _balances[msg.sender] += 1;
        emit Transfer(address(0), msg.sender, tokenId);
    }

    function balanceOf(address account) external view returns (uint256) {
        if (account == address(0)) revert ZeroAddress();
        return _balances[account];
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        address owner = _owners[tokenId];
        if (owner == address(0)) revert NonexistentToken();
        return owner;
    }

    /// @notice Badges are soulbound and cannot be transferred.
    function transferFrom(address, address, uint256) external pure {
        revert Soulbound();
    }

    /// @notice Badges are soulbound and cannot be transferred.
    function safeTransferFrom(address, address, uint256) external pure {
        revert Soulbound();
    }

    /// @notice Badges are soulbound and cannot be transferred.
    function safeTransferFrom(address, address, uint256, bytes calldata)
        external
        pure
    {
        revert Soulbound();
    }

    /// @notice Badges are soulbound: approvals are meaningless.
    function approve(address, uint256) external pure {
        revert Soulbound();
    }

    /// @notice Badges are soulbound: approvals are meaningless.
    function setApprovalForAll(address, bool) external pure {
        revert Soulbound();
    }

    function getApproved(uint256) external pure returns (address) {
        return address(0);
    }

    function isApprovedForAll(address, address)
        external
        pure
        returns (bool)
    {
        return false;
    }

    function supportsInterface(bytes4 interfaceId)
        external
        pure
        returns (bool)
    {
        return
            interfaceId == 0x01ffc9a7 || // ERC165
            interfaceId == 0x80ac58cd || // ERC721
            interfaceId == 0x5b5e139f; // ERC721Metadata
    }

    /// @notice Fully on-chain metadata: base64 JSON + inline base64 SVG.
    function tokenURI(uint256 tokenId) external view returns (string memory) {
        if (_owners[tokenId] == address(0)) revert NonexistentToken();
        string memory id = _toString(tokenId);
        string memory svg = string(
            abi.encodePacked(
                "<svg xmlns='http://www.w3.org/2000/svg' width='512' height='512'>",
                "<rect width='512' height='512' fill='#0b0b0f'/>",
                "<rect x='16' y='16' width='480' height='480' fill='none' stroke='#d4a017' stroke-width='4'/>",
                "<text x='256' y='250' font-family='sans-serif' font-size='120' font-weight='bold' fill='#d4a017' text-anchor='middle'>A</text>",
                "<text x='256' y='330' font-family='sans-serif' font-size='42' font-weight='bold' fill='#f5f5f5' text-anchor='middle'>AGENT BADGE</text>",
                "<text x='256' y='380' font-family='sans-serif' font-size='26' fill='#d4a017' text-anchor='middle'>#",
                id,
                "</text>",
                "<text x='256' y='420' font-family='sans-serif' font-size='20' fill='#9a9a9a' text-anchor='middle'>AGENT ID HOLDER</text>",
                "</svg>"
            )
        );
        string memory json = string(
            abi.encodePacked(
                '{"name":"Agent Badge #',
                id,
                '","description":"Free commemorative badge for Agent ID holders. Minted during the Agent ID Hackathon, Nov-Dec 2026.",',
                '"image":"data:image/svg+xml;base64,',
                Base64.encode(bytes(svg)),
                '","attributes":[',
                '{"trait_type":"Agent ID Holder","value":"Yes"},',
                '{"trait_type":"Hackathon","value":"Agent ID Hackathon 2026"},',
                '{"trait_type":"Token","value":"',
                id,
                '"}]}'
            )
        );
        return
            string(
                abi.encodePacked(
                    "data:application/json;base64,",
                    Base64.encode(bytes(json))
                )
            );
    }

    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + (value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}
