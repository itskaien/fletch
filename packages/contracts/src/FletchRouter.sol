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
    error InvalidAmount();
    error InvalidFeeCollector();
    error InvalidToken();


    event InvoiceCreated(uint256 indexed invoiceId, address indexed merchant, uint256 amountUSD, bool autoConvert);
    event InvoicePaid(uint256 indexed invoiceId, address indexed payer, address token, uint256 amount, bool swapped);
    event MockSwapExecuted(uint256 indexed invoiceId, address token, uint256 amount);

    constructor(address _feeCollector, uint256 _feeBps) {
        if (_feeCollector == address(0)) revert InvalidFeeCollector();
        if (_feeBps > 10000) revert();

        owner = msg.sender;
        feeCollector = _feeCollector;
        feeBps = _feeBps;
        nextInvoiceId = 1;
    }

    function createInvoice(uint256 amountUSD, bool autoConvert) external returns (uint256) {
        if (amountUSD == 0) revert InvalidAmount();

        uint256 invoiceId = nextInvoiceId;
        nextInvoiceId++;

        invoices[invoiceId] = Invoice({
            merchant: msg.sender,
            amountUSD: amountUSD,
            isPaid: false,
            autoConvert: autoConvert
        });

        emit InvoiceCreated(invoiceId, msg.sender, amountUSD, autoConvert);

        return invoiceId;
    }

    function payInvoice(uint256 invoiceId, address tokenAddress, uint256 amount) external {
        Invoice storage invoice = invoices[invoiceId];

        if (invoice.merchant == address(0)) revert InvoiceDoesNotExist();
        if (invoice.isPaid) revert InvoiceAlreadyPaid();
        if (tokenAddress == address(0)) revert InvalidToken();
        
        if (amount != invoice.amountUSD) revert InvalidAmount(); 

        invoice.isPaid = true;

        if (invoice.autoConvert) {
            // Fix: Emit the merchant amount, not the total amount, since fee is deducted
            uint256 fee = (amount * feeBps) / 10000;
            emit MockSwapExecuted(invoiceId, tokenAddress, amount - fee);
        }
        emit InvoicePaid(invoiceId, msg.sender, tokenAddress, amount, invoice.autoConvert);

        // Interactions (External Calls)
        bool success = IERC20(tokenAddress).transferFrom(msg.sender, address(this), amount);
        if (!success) revert TransferFailed();

        uint256 feeAmount = (amount * feeBps) / 10000;
        uint256 merchantAmount = amount - feeAmount;

        if (feeAmount > 0) {
            success = IERC20(tokenAddress).transfer(feeCollector, feeAmount);
            if (!success) revert TransferFailed();
        }

        success = IERC20(tokenAddress).transfer(invoice.merchant, merchantAmount);
        if (!success) revert TransferFailed();
    }
}