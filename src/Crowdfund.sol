// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

interface IERC20 {
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}

contract Crowdfund {
    event Launch(
        uint256 id,
        address indexed creator,
        uint32 startAt,
        uint32 endAt
    );
    event Pledge(
        uint256 id,
        address indexed caller,
        uint256 amount
    );
    event Unpledge(
        uint256 id,
        address indexed caller,
        uint256 amount
    );
    event Cancel(
        uint256 id
    );
    event Claim(
        uint256 id
    );
    event Refund(
        uint256 id,
        address indexed called,
        uint256 amount
    );

    struct Campaign{
        address creator;
        uint256 id;
        uint256 pledged;
        uint256 goal;
        uint32  startAt;
        uint32  endAt;
        bool    claimed;
    }
    
    IERC20 public immutable token;
    
    uint256 public count;

    mapping(uint256 => Campaign) public campaigns;

    mapping(uint256 => mapping(address => uint256)) public pledgedAmount;

    constructor(address _token){
        token = IERC20(_token);
    }

    function launch(uint256 _goal, uint32 _startAt, uint32 _endAt) external {
        require(_startAt >= block.timestamp, "Start < Now");
        require(_startAt < _endAt, "Start > End");
        require(_endAt <= block.timestamp + 90 days, "Campaign duration is more than maximum allowed"); 

        count += 1;
        campaigns[count] = Campaign(
            {
            creator : msg.sender,
            id : count,
            pledged : 0,
            goal : _goal,
            startAt : _startAt,
            endAt : _endAt,
            claimed : false
            }
        );
        
        emit Launch(count, msg.sender, _startAt, _endAt);
    }

    function cancel(uint256 _id) external {
        Campaign memory campaign = campaigns[_id];
        require(campaign.creator == msg.sender, "Not owner");
        require(block.timestamp < campaign.startAt, "Campaign already started");

        delete campaigns[_id];

        emit Cancel(_id);
    }

    function pledge(uint256 _id, uint256 _amount) external {
        Campaign storage campaign = campaigns[_id];
        require(block.timestamp < campaign.endAt, "Campaign already ended");
        require(block.timestamp >= campaign.startAt, "Campaign has not started");

        campaign.pledged += _amount;
        pledgedAmount[_id][msg.sender] += _amount;

        token.transferFrom(msg.sender, address(this), _amount);

        emit Pledge(_id, msg.sender, _amount);
    }
    
    function unpledge(uint256 _id, uint256 _amount) external {
        Campaign storage campaign = campaigns[_id];

        require(pledgedAmount[_id][msg.sender] >= _amount, "Not enough pledged");
        require(block.timestamp < campaign.endAt, "Campaign already ended");
        require(block.timestamp >= campaign.startAt, "Campaign has not started");

        campaign.pledged -= _amount;
        pledgedAmount[_id][msg.sender] -= _amount;
        token.transfer(msg.sender, _amount);

        emit Unpledge(_id, msg.sender, _amount);
    }

    function claim(uint256 _id) external {
        Campaign storage campaign = campaigns[_id];

        require(campaign.creator == msg.sender, "Not owner");
        require(campaign.endAt <= block.timestamp, "Campaign has not yet ended");
        require(campaign.pledged >= campaign.goal, "Did not reach goal");
        require(!campaign.claimed, "Already claimed");

        campaign.claimed = true;

        token.transfer(msg.sender, campaign.pledged);

       

        emit Claim(_id);
    }

    function refund(uint256 _id) external {
        Campaign memory campaign = campaigns[_id];
        require(campaign.endAt <= block.timestamp, "Campaign not yet ended");
        require(campaign.pledged < campaign.goal, "Goal reached");

        uint256 bal = pledgedAmount[_id][msg.sender];
        pledgedAmount[_id][msg.sender] = 0;

        token.transfer(msg.sender, bal);
        emit Refund(_id, msg.sender, bal);
    }

    function getCampaigns(uint256 _id) external view returns (Campaign memory) {
        return campaigns[_id];
    }


}