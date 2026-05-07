// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ImplementationRegistry
/// @notice Minimal delegate proxy with an admin-managed implementation registry.
/// @dev The proxy stores one active implementation and keeps a bounded registry of known addresses.
contract ImplementationRegistry {
    /// @notice Registry record for a known implementation.
    struct Entry {
        address implementation;
        uint64 updatedAt;
        bool active;
    }

    /// @notice Maximum number of implementations accepted by batch helpers.
    uint256 public constant MAX_BATCH = 32;

    /// @notice Address allowed to change the active implementation and registry.
    address public admin;

    address private _activeImplementation;
    mapping(address => Entry) private _entries;
    mapping(address => bool) private _known;
    address[] private _knownList;

    /// @notice Emitted when the active implementation changes.
    event ImplementationSet(address indexed previous, address indexed current, address indexed operator);

    /// @notice Emitted when an implementation is registered or refreshed.
    event ImplementationRegistered(address indexed implementation, uint64 updatedAt);

    /// @notice Emitted when an implementation is removed from active use.
    event ImplementationRevoked(address indexed implementation);

    /// @notice Emitted when admin control is transferred.
    event AdminTransferred(address indexed previous, address indexed next);

    error NotAdmin(address caller);
    error ZeroAddress();
    error UnknownImplementation(address implementation);
    error AlreadyRegistered(address implementation);
    error BatchTooLarge(uint256 size, uint256 max);
    error DuplicateInBatch(address implementation);
    error NoImplementation();
    error InvalidAdmin();
    error NoCode(address implementation);

    modifier onlyAdmin() {
        if (msg.sender != admin) revert NotAdmin(msg.sender);
        _;
    }

    /// @notice Creates the registry and optionally activates an implementation.
    /// @param initialAdmin Address that can manage the registry.
    /// @param initialImplementation Address to activate immediately, or zero.
    constructor(address initialAdmin, address initialImplementation) {
        if (initialAdmin == address(0)) revert InvalidAdmin();
        admin = initialAdmin;
        if (initialImplementation != address(0)) {
            _register(initialImplementation);
            _activate(initialImplementation);
        }
    }

    /// @notice Forwards calls to the active implementation.
    receive() external payable {
        _delegate();
    }

    /// @notice Forwards calls to the active implementation.
    fallback() external payable {
        _delegate();
    }

    /// @notice Returns the active implementation address.
    function impl() external view returns (address) {
        return _activeImplementation;
    }

    /// @notice Registers and activates a new implementation.
    /// @param newImplementation Address of the implementation contract.
    function setImpl(address newImplementation) external onlyAdmin {
        _register(newImplementation);
        _activate(newImplementation);
    }

    /// @notice Registers multiple implementations without changing the active one.
    /// @param implementations Addresses to register.
    /// @return added Number of newly registered implementations.
    function registerBatch(address[] calldata implementations) external onlyAdmin returns (uint256 added) {
        uint256 length = implementations.length;
        if (length > MAX_BATCH) revert BatchTooLarge(length, MAX_BATCH);
        for (uint256 i = 0; i < length; i++) {
            address implementation = implementations[i];
            if (i > 0 && implementations[i - 1] == implementation) revert DuplicateInBatch(implementation);
            if (_known[implementation]) revert AlreadyRegistered(implementation);
            _register(implementation);
            added++;
        }
    }

    /// @notice Removes an implementation from the active registry.
    /// @param implementation Address to revoke.
    function revoke(address implementation) external onlyAdmin {
        if (!_known[implementation]) revert UnknownImplementation(implementation);
        _entries[implementation].active = false;
        _entries[implementation].updatedAt = uint64(block.timestamp);
        if (_activeImplementation == implementation) {
            _activeImplementation = address(0);
            emit ImplementationSet(implementation, address(0), msg.sender);
        }
        emit ImplementationRevoked(implementation);
    }

    /// @notice Transfers registry administration.
    /// @param nextAdmin Address of the next administrator.
    function transferAdmin(address nextAdmin) external onlyAdmin {
        if (nextAdmin == address(0)) revert InvalidAdmin();
        address previous = admin;
        admin = nextAdmin;
        emit AdminTransferred(previous, nextAdmin);
    }

    /// @notice Returns the registry entry for an implementation.
    /// @param implementation Address to inspect.
    function entry(address implementation) external view returns (Entry memory) {
        return _entries[implementation];
    }

    /// @notice Returns whether an implementation is registered.
    /// @param implementation Address to inspect.
    function isRegistered(address implementation) external view returns (bool) {
        return _known[implementation];
    }

    /// @notice Returns the number of registered implementations.
    function registeredCount() external view returns (uint256) {
        return _knownList.length;
    }

    /// @notice Returns a registered implementation by index.
    /// @param index Position in the registration list.
    function knownAt(uint256 index) external view returns (address) {
        return _knownList[index];
    }

    /// @notice Returns a page of registered implementations.
    /// @param offset Start index.
    /// @param limit Maximum number of entries to return.
    function knownPage(uint256 offset, uint256 limit) external view returns (address[] memory page) {
        uint256 total = _knownList.length;
        if (offset >= total || limit == 0) {
            return new address[](0);
        }
        uint256 end = offset + limit;
        if (end > total) {
            end = total;
        }
        page = new address[](end - offset);
        for (uint256 i = offset; i < end; i++) {
            page[i - offset] = _knownList[i];
        }
    }

    /// @notice Returns the code hash of an implementation address.
    /// @param implementation Address to inspect.
    function implementationCodeHash(address implementation) external view returns (bytes32) {
        return keccak256(implementation.code);
    }

    function _register(address implementation) internal {
        if (implementation == address(0)) revert ZeroAddress();
        if (implementation.code.length == 0) revert NoCode(implementation);
        if (!_known[implementation]) {
            _known[implementation] = true;
            _knownList.push(implementation);
        }
        _entries[implementation] = Entry({
            implementation: implementation,
            updatedAt: uint64(block.timestamp),
            active: true
        });
        emit ImplementationRegistered(implementation, uint64(block.timestamp));
    }

    function _activate(address implementation) internal {
        if (implementation == address(0)) revert ZeroAddress();
        if (!_known[implementation]) revert UnknownImplementation(implementation);
        address previous = _activeImplementation;
        _activeImplementation = implementation;
        emit ImplementationSet(previous, implementation, msg.sender);
    }

    function _delegate() internal {
        address implementation = _activeImplementation;
        if (implementation == address(0)) revert NoImplementation();
        assembly {
            calldatacopy(0, 0, calldatasize())
            let result := delegatecall(gas(), implementation, 0, calldatasize(), 0, 0)
            returndatacopy(0, 0, returndatasize())
            switch result
            case 0 {
                revert(0, returndatasize())
            }
            default {
                return(0, returndatasize())
            }
        }
    }
}
