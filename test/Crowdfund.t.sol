 //SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {Crowdfund} from "../src/Crowdfund.sol";
import {MockToken} from "../src/MockToken.sol";

contract CrowdfundTest is Test {
    MockToken token;
    Crowdfund fund;

    address creator = makeAddr("creator");
    address donor1 = makeAddr("donor1");
    address donor2 = makeAddr("donor2");

    uint256 constant GOAL = 100;
    uint32 start;
    uint32 end;

    function setUp() public {
        token = new MockToken();
        fund = new Crowdfund(address (token));

        token.transfer(donor1, 500);
        token.transfer(donor2,500);

        vm.prank(donor1);
        token.approve(address(fund),500);
        vm.prank(donor2);
        token.approve(address(fund),500);

        start = uint32(block.timestamp + 1 hours);
        end = uint32(start + 10 hours);

        vm.prank(creator);
        fund.launch(GOAL, start, end);
    }

    //helper

    function _pledge(address donor, uint256 amount) internal {
        vm.warp(start);
        vm.prank(donor);
        fund.pledge(1, amount);
    }

    //pledge tests
    function test_pledgeUpdatesAndMovesTokens() public {
        _pledge(donor1, 100);

        assertEq(fund.getCampaigns(1).pledged,100);
        assertEq(fund.pledgedAmount(1,donor1), 100);
        assertEq(token.balanceOf(address(fund)), 100);
        assertEq(token.balanceOf(donor1), 400);
    }

    function test_pledgeUpdatesTokensSeparately() public {
        _pledge(donor1, 20);
        _pledge(donor2, 30);

        assertEq(fund.getCampaigns(1).pledged, 50);
        assertEq(fund.pledgedAmount(1,donor1), 20);
        assertEq(fund.pledgedAmount(1,donor2), 30);
        assertEq(token.balanceOf(donor1), 480);
        assertEq(token.balanceOf(donor2), 470);
    }

    function test_cannotPledgeBeforeStart() public {
        vm.warp(start - 1 hours);
        vm.prank(donor1);
        vm.expectRevert("Campaign has not started");
        fund.pledge(1,50);
    }

    function test_cannotPledgeAfterEnd() public {
        vm.warp(end + 10 hours);
        vm.prank(donor1);
        vm.expectRevert("Campaign already ended");
        fund.pledge(1,50);
    }

    //unpledge

    function test_unpledgeGivesTokensBack() public {
        _pledge(donor1, 50);
        _pledge(donor2, 40);

        vm.prank(donor1);
        fund.unpledge(1,30);
        vm.prank(donor2);
        fund.unpledge(1,20);

        assertEq(fund.pledgedAmount(1, donor1), 20);
        assertEq(fund.pledgedAmount(1, donor2), 20);
        assertEq(fund.getCampaigns(1).pledged, 40);
        assertEq(token.balanceOf(donor1), 480);
        assertEq(token.balanceOf(donor2), 480);
    }

    function test_cannotUnpledgeMoreThanPledged() public {
        _pledge(donor1, 90);

        vm.prank(donor1);
        vm.expectRevert("Not enough pledged");
        fund.unpledge(1,100);
    }

    //claim

    function test_cannotClaimTwice() public {
        _pledge(donor1, 100);
        vm.warp(end + 1 hours);

        vm.prank(creator);
        fund.claim(1);
        vm.prank(creator);
        vm.expectRevert("Already claimed");
        fund.claim(1);
    }

    function test_onlyCreatorCanClaim() public {
        _pledge(donor1, 100);
        vm.warp(end + 1 hours);

        vm.prank(donor1);
        vm.expectRevert("Not owner");
        fund.claim(1);
    }

    function test_cannotClaimIfGoalNotReached() public {
        _pledge(donor1, 50);
        vm.warp(end + 1 hours);

        vm.prank(creator);
        vm.expectRevert("Did not reach goal");
        fund.claim(1);
    }

    //refund

    function test_canRefundOnlyOnce() public {
        _pledge(donor1, 50);
        _pledge(donor2, 40);

        vm.warp(end + 1 hours);

        vm.prank(donor1);
        fund.refund(1);
        assertEq(fund.pledgedAmount(1,donor1), 0);
        assertEq(token.balanceOf(donor1), 500);

        vm.prank(donor1); // calling again but there will bo no refund
        fund.refund(1);
        assertEq(fund.pledgedAmount(1,donor1), 0);
        assertEq(token.balanceOf(donor1), 500);

        // donor2's funds are still safe
        assertEq(fund.pledgedAmount(1, donor2), 40);
        assertEq(token.balanceOf(donor2), 460);
    }

    //cancel

    function test_cannotCancelAfterStart() public {
        vm.warp(start);
        vm.prank(creator);
        vm.expectRevert("Campaign already started");
        fund.cancel(1);
    }

}