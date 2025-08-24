// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.Upgradeable.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol"; 

contract NanoEnergyEcosystem is OwnableUpgradeable {
    using SafeMath for uint256;
    using Counters for Counters.Counter;

    IERC20 public nanoToken;
    address public aiArm;
    address public walletAddress;
    address public bitcoinExchangeContract;

    struct ResearchProject {
        uint256 projectId;
        string name;
        string description;
        uint256 fundingGoal;
        uint256 currentFunding;
        address[] contributors;
        uint256 completionDate;
        bool completed;
        bool has3DModel; 
        string 3DModelURL; 
        bool isSpaceExploration; 
        string targetLocation; 
        string missionObjective; 
    }

    Counters.Counter private _projectIdCounter;
    mapping(uint256 => ResearchProject) public researchProjects;

    struct EnergySavingsData {
        uint256 projectId;
        uint256 energySaved;
        uint256 timestamp;
    }

    mapping(uint256 => EnergySavingsData[]) public projectEnergySavings;

    struct 3DPrintingOrder {
        uint256 orderId; 
        uint256 projectId; 
        string partName; 
        string material; 
        uint256 quantity; 
        address manufacturer; 
        uint256 estimatedCost; 
        uint264 orderStatus; 
    }

    struct ManufacturingOrder {
        uint256 orderId; 
        uint264 projectId; 
        address manufacturer; 
        uint264 estimatedCompletionTime; 
        uint264 actualCompletionTime; 
        uint264 actualCost; 
        uint264 orderStatus; 
    }

    Counters.Counter private _3DPrintingOrderCounter;
    Counters.Counter private _manufacturingOrderCounter; 
    mapping(uint256 => 3DPrintingOrder) public 3DPrintingOrders;
    mapping(uint256 => ManufacturingOrder) public ManufacturingOrders;

    event ProjectCreated(uint256 projectId, string name, string description, uint256 fundingGoal);
    event FundingReceived(uint256 projectId, address contributor, uint256 amount);
    event ProjectCompleted(uint256 projectId);
    event EnergySavingsRecorded(uint256 projectId, uint256 energySaved);
    event 3DPrintingOrderCreated(uint256 orderId, uint256 projectId, string partName);
    event ManufacturingOrderCreated(uint256 orderId, uint256 projectId, address manufacturer);
    event SpaceExplorationProjectCreated(uint256 projectId, string targetLocation, string missionObjective);
    event TokenDistribution(address recipient, uint256 amount);

    constructor(address _nanoToken, address _aiArm, address _walletAddress, address _bitcoinExchangeContract) {
        nanoToken = IERC20(_nanoToken);
        aiArm = _aiArm;
        walletAddress = _walletAddress;
        bitcoinExchangeContract = _bitcoinExchangeContract;
    }

    function createProject(
        string memory _name,
        string memory _description,
        uint256 _fundingGoal,
        bool _isSpaceExploration,
        string memory _targetLocation,
        string memory _missionObjective 
    ) public onlyOwner {
        uint256 projectId = _projectIdCounter.current();
        _projectIdCounter.increment();

        researchProjects[projectId] = ResearchProject({
            projectId: projectId,
            name: _name,
            description: _description,
            fundingGoal: _fundingGoal,
            currentFunding: 0,
            contributors: new address[](0),
            completionDate: 0,
            completed: false,
            has3DModel: false, 
            3DModelURL: "",
            isSpaceExploration: _isSpaceExploration,
            targetLocation: _targetLocation,
            missionObjective: _missionObjective
        });

        if (_isSpaceExploration) {
            emit SpaceExplorationProjectCreated(projectId, _targetLocation, _missionObjective); 
        }

        emit ProjectCreated(projectId, _name, _description, _fundingGoal);
    }

    function fundProject(uint256 _projectId) public payable {
        require(researchProjects[_projectId].fundingGoal > researchProjects[_projectId].currentFunding, "Project fully funded");

        uint256 amount = msg.value;
        researchProjects[_projectId].currentFunding += amount;
        researchProjects[_projectId].contributors.push(msg.sender);

        emit FundingReceived(_projectId, msg.sender, amount);
    }

    function completeProject(uint256 _projectId) public onlyOwner {
        require(!researchProjects[_projectId].completed, "Project already completed");
        researchProjects[_projectId].completed = true;
        researchProjects[_projectId].completionDate = block.timestamp;

        emit ProjectCompleted(_projectId);
    }

    function recordEnergySavings(uint256 _projectId, uint256 _energySaved) public onlyOwner {
        projectEnergySavings[_projectId].push(EnergySavingsData({
            projectId: _projectId,
            energySaved: _energySaved,
            timestamp: block.timestamp
        }));

        emit EnergySavingsRecorded(_projectId, _energySaved);
    }

    function create3DPrintingOrder(
        uint256 _projectId, 
        string memory _partName, 
        string memory _material, 
        uint256 _quantity
    ) public onlyOwner {
        require(researchProjects[_projectId].completed, "Project not yet completed"); 

        uint256 orderId = _3DPrintingOrderCounter.current();
        _3DPrintingOrderCounter.increment();

        3DPrintingOrders[orderId] = 3DPrintingOrder({
            projectId: _projectId,
            partName: _partName,
            material: _material,
            quantity: _quantity,
            manufacturer: address(0), 
            estimatedCost: 0, 
            orderStatus: 0 
        });

        callAIArm(_projectId, _partName, _material, _quantity);

        emit 3DPrintingOrderCreated(orderId, _projectId, _partName);
    }

    function callAIArm(
        uint256 _projectId, 
        string memory _partName, 
        string memory _material, 
        uint256 _quantity 
    ) internal {
        bytes memory data = abi.encode(_projectId, _partName, _material, _quantity);
        (bool success, bytes memory result) = aiArm.call(data); 

        if (success) {
            (address manufacturer, uint256 estimatedCost) = abi.decode(result, (address, uint256));
            3DPrintingOrders[_3DPrintingOrderCounter.current()-1].manufacturer = manufacturer;
            3DPrintingOrders[_3DPrintingOrderCounter.current()-1].estimatedCost = estimatedCost;
        } else {
            // Error Handling
        }
    }

    function distributeTokens(uint256 _amount) public onlyOwner {
        nanoToken.transfer(walletAddress, _amount);
        emit TokenDistribution(walletAddress, _amount);
    }

    function exchangeNanoToBitcoin(uint256 _nanoAmount) public {
        require(bitcoinExchangeContract != address(0), "Bitcoin exchange not available.");
        require(nanoToken.balanceOf(msg.sender) >= _nanoAmount, "Insufficient Nano-Token balance.");

        nanoToken.transferFrom(msg.sender, bitcoinExchangeContract, _nanoAmount);

        (bool success, bytes memory result) = bitcoinExchangeContract.call(
            abi.encodeWithSignature("exchangeNanoForBitcoin(uint256, address)", _nanoAmount, msg.sender)
        );

        require(success, "Bitcoin exchange failed.");
    }

    function exchangeBitcoinToNano(uint256 _bitcoinAmount) public {
        require(bitcoinExchangeContract != address(0), "Bitcoin exchange not available.");

        (bool success, bytes memory result) = bitcoinExchangeContract.call(
            abi.encodeWithSignature("exchangeBitcoinForNano(uint256, address)", _bitcoinAmount, msg.sender)
        );

        require(success, "Nano token exchange failed.");
    }
}