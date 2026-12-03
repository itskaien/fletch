// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/FletchRouter.sol";
import "../src/MockERC20.sol";

contract FletchRouterTest is Test {
    FletchRouter public router;
    MockERC20 public token;

    address public owner = address(1);
    address public merchant = address(2);
    address public buyer = address(3);
    address public feeCollector = address(4);

    function setUp() public {
        vm.startPrank(owner);
        router = new FletchRouter(feeCollector, 50); // 0.5% fee
        token = new MockERC20();
        vm.stopPrank();

        token.mint(buyer, 1000 * 10**18);
    }

    function test_CreateAndPayInvoice() public {
        // 1. Merchant creates an invoice for $100
        vm.startPrank(merchant);
        uint256 invoiceId = router.createInvoice(100 * 10**18, true);
        vm.stopPrank();

        // 2. Buyer approves the router to spend tokens
        vm.startPrank(buyer);
        token.approve(address(router), 100 * 10**18);

        // 3. Buyer pays the invoice
        router.payInvoice(invoiceId, address(token), 100 * 10**18);
        vm.stopPrank();

        // 4. Assertions 
        uint256 expectedFee = (100 * 10**18 * 50) / 10000;
        uint256 expectedMerchantAmount = (100 * 10**18) - expectedFee;

        assertEq(token.balanceOf(feeCollector), expectedFee, "Fee collector balance incorrect");
        assertEq(token.balanceOf(merchant), expectedMerchantAmount, "Merchant balance incorrect");

        // 5. Assert invoice is marked as paid
        (, , bool isPaid, ) = router.invoices(invoiceId);
        assertTrue(isPaid, "Invoice should be marked as paid");
    }

        function test_RevertIf_PayingWrongAmount() public {
        // 1. Merchant creates an invoice for $100
        vm.startPrank(merchant);
        uint256 invoiceId = router.createInvoice(100 * 10**18, true);
        vm.stopPrank();

        // 2. Buyer approves the router
        vm.startPrank(buyer);
        token.approve(address(router), 100 * 10**18);

        // 3. Buyer tries to pay only $1 for a $100 invoice
        // We expect this to revert with InvalidAmount
        vm.expectRevert(FletchRouter.InvalidAmount.selector);
        router.payInvoice(invoiceId, address(token), 1 * 10**18);
        vm.stopPrank();
    }
}