// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20Minimal} from "./IERC20Minimal.sol";

/// @title AevumSplitPay — escrow invoice payments with automatic splits on Aevum Testnet
/// @notice Merchant creates an invoice with 1-5 payees and basis-point splits.
///         Payer funds it in tUSD8 (escrowed). Merchant (or payer after delivery window)
///         releases: funds split instantly. Expired / cancelled unpaid invoices cost nothing;
///         funded invoices can be refunded before release if expired or cancelled by merchant.
/// @dev Written for Aevum chain 44005, Shanghai EVM. No Cancun opcodes. No external deps.
contract AevumSplitPay {
    IERC20Minimal public immutable token;
    uint256 public nextInvoiceId = 1;
    uint256 public constant MAX_PAYEES = 5;
    uint256 public constant BPS = 10_000;

    enum Status { None, Open, Funded, Released, Refunded, Cancelled }

    struct Invoice {
        address merchant;
        address payer; // address(0) = anyone may pay
        uint256 amount; // tUSD8 base units (6 decimals)
        uint64 expiresAt;
        Status status;
        address[] payees;
        uint16[] splitsBps; // sums to 10000
        string memo;
    }

    mapping(uint256 => Invoice) private _invoices;
    // Confirmation-of-Payee registry: an address publishes a display name for itself.
    mapping(address => string) public payeeName;
    mapping(address => uint256[]) public merchantInvoices;

    bool private _locked;
    modifier nonReentrant() { require(!_locked, "REENTRANT"); _locked = true; _; _locked = false; }

    event PayeeNamed(address indexed account, string name);
    event InvoiceCreated(uint256 indexed id, address indexed merchant, uint256 amount, uint64 expiresAt, string memo);
    event InvoiceFunded(uint256 indexed id, address indexed payer, uint256 amount);
    event InvoiceReleased(uint256 indexed id, address indexed payee, uint256 amount);
    event InvoiceCompleted(uint256 indexed id);
    event InvoiceRefunded(uint256 indexed id, address indexed payer, uint256 amount);
    event InvoiceCancelled(uint256 indexed id);

    constructor(address token_) { require(token_ != address(0), "TOKEN_ZERO"); token = IERC20Minimal(token_); }

    function setPayeeName(string calldata name_) external {
        require(bytes(name_).length > 0 && bytes(name_).length <= 64, "NAME_LEN");
        payeeName[msg.sender] = name_;
        emit PayeeNamed(msg.sender, name_);
    }

    function createInvoice(address payer, uint256 amount, uint64 expiresAt, address[] calldata payees, uint16[] calldata splitsBps, string calldata memo) external returns (uint256 id) {
        require(amount > 0, "AMOUNT_ZERO");
        require(expiresAt > block.timestamp, "EXPIRY_PAST");
        require(payees.length >= 1 && payees.length <= MAX_PAYEES, "PAYEES_LEN");
        require(payees.length == splitsBps.length, "SPLITS_LEN");
        uint256 sum; for (uint256 i; i < payees.length; ++i) { require(payees[i] != address(0), "PAYEE_ZERO"); sum += splitsBps[i]; }
        require(sum == BPS, "SPLITS_SUM");
        id = nextInvoiceId++;
        Invoice storage inv = _invoices[id];
        inv.merchant = msg.sender; inv.payer = payer; inv.amount = amount; inv.expiresAt = expiresAt; inv.status = Status.Open; inv.memo = memo;
        inv.payees = payees; inv.splitsBps = splitsBps;
        merchantInvoices[msg.sender].push(id);
        emit InvoiceCreated(id, msg.sender, amount, expiresAt, memo);
    }

    function getInvoice(uint256 id) external view returns (address merchant, address payer, uint256 amount, uint64 expiresAt, Status status, address[] memory payees, uint16[] memory splitsBps, string memory memo) {
        Invoice storage inv = _invoices[id]; require(inv.status != Status.None, "NO_INVOICE");
        return (inv.merchant, inv.payer, inv.amount, inv.expiresAt, inv.status, inv.payees, inv.splitsBps, inv.memo);
    }

    /// @notice Fund an open invoice: tUSD8 moves payer -> this contract (escrow).
    function payInvoice(uint256 id) external nonReentrant {
        Invoice storage inv = _invoices[id];
        require(inv.status == Status.Open, "NOT_OPEN");
        require(block.timestamp <= inv.expiresAt, "EXPIRED");
        require(inv.payer == address(0) || inv.payer == msg.sender, "WRONG_PAYER");
        inv.status = Status.Funded; // CEI before transfer
        // remember actual funder for refunds (payer field may be zero)
        inv.payer = msg.sender;
        require(token.transferFrom(msg.sender, address(this), inv.amount), "TRANSFER_FAIL");
        emit InvoiceFunded(id, msg.sender, inv.amount);
    }

    /// @notice Release escrow: split to payees. Merchant only, any time while Funded.
    ///         Last payee receives remainder so splits always sum exactly to amount (no dust locked).
    function release(uint256 id) external nonReentrant {
        Invoice storage inv = _invoices[id];
        require(inv.status == Status.Funded, "NOT_FUNDED");
        require(msg.sender == inv.merchant, "NOT_MERCHANT");
        inv.status = Status.Released;
        uint256 sent;
        for (uint256 i; i < inv.payees.length; ++i) {
            uint256 share = (i == inv.payees.length - 1) ? (inv.amount - sent) : (inv.amount * inv.splitsBps[i]) / BPS;
            sent += share;
            if (share > 0) { require(token.transfer(inv.payees[i], share), "TRANSFER_FAIL"); emit InvoiceReleased(id, inv.payees[i], share); }
        }
        emit InvoiceCompleted(id);
    }

    /// @notice Refund a funded invoice: merchant can refund any time before release;
    ///         anyone can trigger refund after expiry.
    function refund(uint256 id) external nonReentrant {
        Invoice storage inv = _invoices[id];
        require(inv.status == Status.Funded, "NOT_FUNDED");
        require(msg.sender == inv.merchant || block.timestamp > inv.expiresAt, "NOT_ALLOWED_YET");
        inv.status = Status.Refunded;
        require(token.transfer(inv.payer, inv.amount), "TRANSFER_FAIL");
        emit InvoiceRefunded(id, inv.payer, inv.amount);
    }

    function cancel(uint256 id) external {
        Invoice storage inv = _invoices[id];
        require(inv.status == Status.Open, "NOT_OPEN");
        require(msg.sender == inv.merchant, "NOT_MERCHANT");
        inv.status = Status.Cancelled;
        emit InvoiceCancelled(id);
    }

    /// @notice Convenience atomic flow: create + fund + release in separate calls is safer for UX,
    ///         this helper does fund+release in one tx when payer == caller and merchant pre-created invoice is not needed.
    function payAndSplit(address[] calldata payees, uint16[] calldata splitsBps, uint256 amount, string calldata memo) external nonReentrant returns (uint256 id) {
        require(amount > 0, "AMOUNT_ZERO");
        require(payees.length >= 1 && payees.length <= MAX_PAYEES && payees.length == splitsBps.length, "LEN");
        uint256 sum; for (uint256 i; i < payees.length; ++i) { require(payees[i] != address(0), "PAYEE_ZERO"); sum += splitsBps[i]; }
        require(sum == BPS, "SPLITS_SUM");
        id = nextInvoiceId++;
        Invoice storage inv = _invoices[id];
        inv.merchant = msg.sender; inv.payer = msg.sender; inv.amount = amount; inv.expiresAt = uint64(block.timestamp); inv.status = Status.Released; inv.memo = memo; inv.payees = payees; inv.splitsBps = splitsBps;
        uint256 sent;
        for (uint256 i; i < payees.length; ++i) {
            uint256 share = (i == payees.length - 1) ? (amount - sent) : (amount * splitsBps[i]) / BPS;
            sent += share;
            if (share > 0) require(token.transferFrom(msg.sender, payees[i], share), "TRANSFER_FAIL");
            emit InvoiceReleased(id, payees[i], share);
        }
        emit InvoiceFunded(id, msg.sender, amount);
        emit InvoiceCompleted(id);
    }
}
