// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC20 {
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
    function transfer(address recipient, uint256 amount) external returns (bool);
}

contract FletchRouter {
    struct Invoice {
        address merchant;
        uint256 amountUSD;
        bool isPaid;
        bool autoConvert;
    }

    address public owner;
    address public feeCollector;
    uint256 public feeBps;
    uint256 public nextInvoiceId;

    mapping(uint256 => Invoice) public invoices;

    error InvoiceDoesNotExist();
    error InvoiceAlreadyPaid();
    error TransferFailed();

    event InvoiceCreated(uint256 indexed invoiceId, address indexed merchant, uint256 amountUSD, bool autoConvert);
    event InvoicePaid(uint256 indexed invoiceId, address indexed payer, address token, uint256 amount, bool swapped);
    event MockSwapExecuted(uint256 indexed invoiceId, address token, uint256 amount);

    constructor(address _feeCollector, uint256 _feeBps) {
        owner = msg.sender;
        feeCollector = _feeCollector;
        feeBps = _feeBps;
        nextInvoiceId = 1;
    }
}