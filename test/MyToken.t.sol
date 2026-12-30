// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {MyToken} from "../src/MyToken.sol";

contract MyTokenTest is Test {
    MyToken token;

    address creator = makeAddr("creator");
    address user = makeAddr("user");
    address receiver = makeAddr("receiver");

    string name;
    string symbol;
    uint8 decimals;
    uint256 tokenAmount;

    function setUp() public {
        name = "CFToken";
        symbol = "CFT";
        decimals = 18;
        tokenAmount = 1000; 
        vm.prank(creator);
        token = new MyToken(name, symbol, decimals, tokenAmount);
        vm.prank(creator);
        token.transfer(user, 100);
    }

    function test_startingState() public view {
        assertEq(token.name(), "CFToken");
        assertEq(token.symbol(), "CFT");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), 1000);
        assertEq(token.balanceOf(user), 100);
    }

    function test_transferMovesTokens() public {
        vm.prank(creator);
        token.transfer(user, 100);
        assertEq(token.balanceOf(creator), 800);
        assertEq(token.balanceOf(user), 200);
    }

    function test_tranferToNullAddress() public {
        vm.prank(user);
        vm.expectRevert("Invalid recipient");
        token.transfer(address(0), 100);
    }

    function test_transferMoreThanBalance() public {
        vm.prank(user);
        vm.expectRevert("Insufficient tokens");
        token.transfer(receiver, 500);
    }
 
    function test_approve() public {
        vm.prank(creator);
        token.approve(user, 100);
        assertEq(token.allowance(creator,user), 100);
    }

    function test_transferFromMovesTokens() public {
        vm.prank(creator);
        token.approve(user, 100);
        vm.prank(user);
        token.transferFrom(creator, receiver, 100);
        assertEq(token.allowance(creator,user), 0);
        assertEq(token.balanceOf(creator), 800);
        assertEq(token.balanceOf(receiver), 100);
    }

    function test_transferFromToAdressNull() public {
        vm.prank(creator);
        token.approve(user, 100);
        vm.prank(user);
        vm.expectRevert("Invalid recipient");
        token.transferFrom(creator, address(0), 100);
    }
    
    function test_transferFromWithInsufficientBalance() public {
        vm.prank(creator);
        token.approve(user, 1000);
        vm.prank(user);
        vm.expectRevert("Insufficient tokens");
        token.transferFrom(creator, receiver, 1000);
    }

    function test_transferFromMoreThanAllowance() public {
        vm.prank(creator);
        token.approve(user,100);
        vm.prank(user);
        vm.expectRevert("Not enough allowance");
        token.transferFrom(creator, receiver, 200);
    }

    function test_burn() public {
        vm.prank(user);
        token.burn(50);
        assertEq(token.balanceOf(user), 50);
        assertEq(token.totalSupply(), 950);
    }

    function test_burnMoreThanBalance() public {
        vm.prank(user);
        vm.expectRevert("Insufficient tokens");
        token.burn(200);
    }
}