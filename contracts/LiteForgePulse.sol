// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/// @title LiteForge Pulse
/// @notice On-chain community wall + tip jar for the LitVM LiteForge testnet.
///         Anyone can post a message (optionally attaching a zkLTC tip),
///         like messages, and tip the jar. Top tippers are tracked on-chain.
contract LiteForgePulse {
    struct Message {
        address author;
        string name;
        string text;
        uint256 tip;        // zkLTC attached to this message (wei)
        uint256 likes;
        uint256 timestamp;
    }

    address public owner;
    Message[] private _messages;
    mapping(address => uint256) public totalTippedBy;
    mapping(address => bool) private _isTipper;
    mapping(address => uint256) public lastPostAt;
    mapping(uint256 => mapping(address => bool)) public hasLiked;
    address[] private _tippers;

    uint256 public totalTips;      // lifetime zkLTC tipped (wei)
    uint256 public totalLikes;
    uint256 public constant MAX_NAME = 32;
    uint256 public constant MAX_TEXT = 280;
    uint256 public constant POST_COOLDOWN = 5 seconds;

    event MessagePosted(uint256 indexed id, address indexed author, string name, uint256 tip, uint256 timestamp);
    event Tipped(address indexed from, uint256 amount, uint256 totalTips);
    event MessageLiked(uint256 indexed id, address indexed liker, uint256 likes);
    event Withdrawn(address indexed to, uint256 amount);

    constructor() {
        owner = msg.sender;
    }

    /// @notice Post a message to the wall. Attach zkLTC to tip with your post.
    function postMessage(string calldata name, string calldata text) external payable returns (uint256 id) {
        require(bytes(name).length > 0 && bytes(name).length <= MAX_NAME, "name 1-32 chars");
        require(bytes(text).length > 0 && bytes(text).length <= MAX_TEXT, "text 1-280 chars");
        require(block.timestamp >= lastPostAt[msg.sender] + POST_COOLDOWN, "cooldown");
        lastPostAt[msg.sender] = block.timestamp;

        id = _messages.length;
        _messages.push(Message({
            author: msg.sender,
            name: name,
            text: text,
            tip: msg.value,
            likes: 0,
            timestamp: block.timestamp
        }));
        if (msg.value > 0) _recordTip(msg.sender, msg.value);
        emit MessagePosted(id, msg.sender, name, msg.value, block.timestamp);
    }

    /// @notice Tip the jar without posting.
    function tip() external payable {
        require(msg.value > 0, "tip > 0");
        _recordTip(msg.sender, msg.value);
    }

    receive() external payable {
        if (msg.value > 0) _recordTip(msg.sender, msg.value);
    }

    function likeMessage(uint256 id) external {
        require(id < _messages.length, "no such message");
        require(!hasLiked[id][msg.sender], "already liked");
        hasLiked[id][msg.sender] = true;
        _messages[id].likes += 1;
        totalLikes += 1;
        emit MessageLiked(id, msg.sender, _messages[id].likes);
    }

    function _recordTip(address from, uint256 amount) internal {
        totalTips += amount;
        totalTippedBy[from] += amount;
        if (!_isTipper[from]) {
            _isTipper[from] = true;
            _tippers.push(from);
        }
        emit Tipped(from, amount, totalTips);
    }

    // ---- Views ----
    function messageCount() external view returns (uint256) {
        return _messages.length;
    }

    function tipperCount() external view returns (uint256) {
        return _tippers.length;
    }

    function getMessage(uint256 id) external view returns (Message memory) {
        require(id < _messages.length, "no such message");
        return _messages[id];
    }

    /// @notice Newest-first page of messages.
    function getMessages(uint256 offset, uint256 limit) external view returns (Message[] memory page) {
        uint256 total = _messages.length;
        if (offset >= total || limit == 0) return new Message[](0);
        uint256 count = total - offset;
        if (count > limit) count = limit;
        page = new Message[](count);
        for (uint256 i = 0; i < count; i++) {
            page[i] = _messages[total - 1 - offset - i];
        }
    }

    /// @notice Top tippers, descending by lifetime tip (read-only sort).
    function getTopTippers(uint256 limit) external view returns (address[] memory addrs, uint256[] memory amounts) {
        uint256 n = _tippers.length;
        address[] memory sorted = new address[](n);
        for (uint256 i = 0; i < n; i++) sorted[i] = _tippers[i];
        for (uint256 i = 0; i < n; i++) {
            for (uint256 j = i + 1; j < n; j++) {
                if (totalTippedBy[sorted[j]] > totalTippedBy[sorted[i]]) {
                    address tmp = sorted[i];
                    sorted[i] = sorted[j];
                    sorted[j] = tmp;
                }
            }
        }
        uint256 count = n < limit ? n : limit;
        addrs = new address[](count);
        amounts = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            addrs[i] = sorted[i];
            amounts[i] = totalTippedBy[sorted[i]];
        }
    }

    function stats() external view returns (uint256 messages, uint256 tippers, uint256 tips, uint256 likes, uint256 balance) {
        return (_messages.length, _tippers.length, totalTips, totalLikes, address(this).balance);
    }

    /// @notice Owner can sweep the tip jar (testnet zkLTC).
    function withdraw() external {
        require(msg.sender == owner, "owner only");
        uint256 amount = address(this).balance;
        require(amount > 0, "empty");
        (bool ok, ) = payable(owner).call{value: amount}("");
        require(ok, "transfer failed");
        emit Withdrawn(owner, amount);
    }
}
