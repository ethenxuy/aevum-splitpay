// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {AevumSplitPay} from "../src/AevumSplitPay.sol";
import {MockTUSD8} from "../src/MockTUSD8.sol";

interface Vm {
    function prank(address) external;
    function warp(uint256) external;
    function expectRevert(bytes calldata) external;
}

contract AevumSplitPayTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    MockTUSD8 token; AevumSplitPay pay;
    address merchant = address(0xA11CE); address payer = address(0xB0B);
    address alice = address(0xCAFE); address bob = address(0xD00D);

    function setUp() public {
        token = new MockTUSD8(); pay = new AevumSplitPay(address(token));
        token.mint(payer, 1_000_000_000); // 1000 tUSD8
    }
    function assertEq(uint256 a, uint256 b, string memory m) internal pure { require(a==b, m); }
    function assertEq(address a, address b, string memory m) internal pure { require(a==b, m); }

    function _splits() internal view returns (address[] memory p, uint16[] memory s) {
        p = new address[](2); p[0]=alice; p[1]=bob; s = new uint16[](2); s[0]=7000; s[1]=3000;
    }
    function _create() internal returns (uint256 id) {
        (address[] memory p, uint16[] memory s) = _splits();
        vm.prank(merchant); id = pay.createInvoice(payer, 100_000_000, uint64(block.timestamp+1 days), p, s, "Invoice #1 - logo design");
    }
    function test_CreateInvoice() public {
        uint256 id = _create(); assertEq(id, 1, "id");
        (address m,,,, AevumSplitPay.Status st,,,) = pay.getInvoice(id);
        assertEq(m, merchant, "merchant"); require(st==AevumSplitPay.Status.Open, "open");
    }
    function test_PayAndReleaseSplits70_30() public {
        uint256 id = _create();
        vm.prank(payer); token.approve(address(pay), 100_000_000);
        vm.prank(payer); pay.payInvoice(id);
        assertEq(token.balanceOf(address(pay)), 100_000_000, "escrow");
        vm.prank(merchant); pay.release(id);
        assertEq(token.balanceOf(alice), 70_000_000, "alice 70");
        assertEq(token.balanceOf(bob), 30_000_000, "bob 30");
        assertEq(token.balanceOf(address(pay)), 0, "empty");
    }
    function test_SplitRoundingNoDust() public {
        // 1 unit (0.000001) split 70/30: first gets 0, last gets remainder 1 - nothing locked
        (address[] memory p, uint16[] memory s) = _splits();
        vm.prank(merchant); uint256 id = pay.createInvoice(payer, 1, uint64(block.timestamp+1 days), p, s, "dust");
        vm.prank(payer); token.approve(address(pay), 1);
        vm.prank(payer); pay.payInvoice(id);
        vm.prank(merchant); pay.release(id);
        assertEq(token.balanceOf(alice)+token.balanceOf(bob), 1, "total out");
        assertEq(token.balanceOf(address(pay)), 0, "no dust");
    }
    function test_RefundAfterExpiry() public {
        uint256 id = _create();
        vm.prank(payer); token.approve(address(pay), 100_000_000);
        vm.prank(payer); pay.payInvoice(id);
        uint256 before = token.balanceOf(payer);
        vm.warp(block.timestamp + 2 days);
        pay.refund(id); // anyone after expiry
        assertEq(token.balanceOf(payer), before+100_000_000, "refunded");
    }
    function test_WrongPayerReverts() public {
        uint256 id = _create();
        vm.prank(alice); token.approve(address(pay), 100_000_000);
        vm.prank(alice); vm.expectRevert(bytes("WRONG_PAYER")); pay.payInvoice(id);
    }
    function test_BadSplitsRevert() public {
        address[] memory p = new address[](1); p[0]=alice; uint16[] memory s = new uint16[](1); s[0]=9000;
        vm.prank(merchant); vm.expectRevert(bytes("SPLITS_SUM"));
        pay.createInvoice(payer, 100, uint64(block.timestamp+1 days), p, s, "bad");
    }
    function test_DoublePayReverts() public {
        uint256 id = _create();
        vm.prank(payer); token.approve(address(pay), 200_000_000);
        vm.prank(payer); pay.payInvoice(id);
        vm.prank(payer); vm.expectRevert(bytes("NOT_OPEN")); pay.payInvoice(id);
    }
    function test_PayAndSplitAtomic() public {
        (address[] memory p, uint16[] memory s) = _splits();
        vm.prank(payer); token.approve(address(pay), 50_000_000);
        vm.prank(payer); pay.payAndSplit(p, s, 50_000_000, "instant split");
        assertEq(token.balanceOf(alice), 35_000_000, "alice");
        assertEq(token.balanceOf(bob), 15_000_000, "bob");
    }
    function test_PayeeNameRegistry() public {
        vm.prank(alice); pay.setPayeeName("Alice Design Studio");
        require(keccak256(bytes(pay.payeeName(alice)))==keccak256(bytes("Alice Design Studio")), "name");
    }
    function test_CancelOpen() public {
        uint256 id = _create();
        vm.prank(merchant); pay.cancel(id);
        (,,,, AevumSplitPay.Status st,,,) = pay.getInvoice(id);
        require(st==AevumSplitPay.Status.Cancelled, "cancelled");
    }
    function test_ReleaseByNonMerchantReverts() public {
        uint256 id = _create();
        vm.prank(payer); token.approve(address(pay), 100_000_000);
        vm.prank(payer); pay.payInvoice(id);
        vm.prank(payer); vm.expectRevert(bytes("NOT_MERCHANT")); pay.release(id);
    }
}
