FlexFare  Dynamic Pricing Algorithm

FlexFare is a sophisticated onchain dynamic pricing system deployed on the Stacks blockchain that calculates ride fares in realtime based on supply, demand, weather conditions, and traffic data. Built with Clarity smart contracts, FlexFare provides transparent, auditable, and fair pricing mechanisms for modern transportation platforms.

 Overview

Traditional ridesharing pricing often relies on centralized algorithms that lack transparency. FlexFare puts pricing logic directly on the blockchain, allowing supply, demand, weather, and traffic data to determine fares automatically through immutable smart contracts. This ensures fair pricing, prevents manipulation, and provides complete auditability through an onchain price history.

 Key Features

 Core Pricing Engine
 RealTime Calculations: Fares recalculated on every request based on current conditions
 MultiFactor Analysis: Supply, demand, weather, and traffic all influence pricing
 Transparent Multipliers: Each factor's contribution is independently tracked and auditable
 Bounded Pricing: MIN_FARE and MAX_FARE guardrails prevent extreme price swings
 Distance Integration: Base fares scale with route distance for accurate pricing

 Market Dynamics
 SupplyDemand Multiplier: Automatically adjusts based on active drivers vs. waiting passengers
   Lower multipliers during driver surplus
   Higher multipliers during highdemand periods
   Ratiobased calculation ensures fair market dynamics

 Demand Scoring: Passenger count directly influences pricing
   Scales from 1.0x at low demand to 2.5x during peak demand
   Encourages driver participation during busy periods

 Environmental Integration
 Weather Multipliers: Accounts for road conditions
   Clear: 1.0x (standard rate)
   Rainy: 1.2x (+20% for safety conditions)
   Snowy: 1.5x (+50% for hazardous conditions)
   Stormy: 2.0x (+100% for severe conditions)

 Traffic Monitoring: Factors realtime congestion levels
   0% congestion: 1.0x
   100% congestion: 1.2x (+20%)
   Linear scaling for accurate delay compensation

 Data Management
 Oracle Provider Registry: Manage trusted data sources for metrics
 Provider Reputation: Track data provider quality scores
 Data Freshness Validation: Prevent stale data from skewing prices (100 block threshold)
 SupplyDemand History: Complete historical record of market ratios
 Price Auditing: Immutable price history with all component multipliers

 Smart Contract Architecture

 Data Structures

Routes: Base transportation routes with distance and activation status

{
  routeid: uint,
  origin: string,
  destination: string,
  basedistance: uint,
  createdat: uint,
  isactive: bool
}


Route Metrics: Realtime conditions per route

{
  routeid: uint,
  activedrivers: uint,
  activepassengers: uint,
  trafficlevel: uint,
  weathercondition: string,
  lastupdated: uint,
  demandscore: uint
}


Price History: Auditable pricing records

{
  routeid: uint,
  timestamp: uint,
  calculatedfare: uint,
  supplymultiplier: uint,
  demandmultiplier: uint,
  weathermultiplier: uint,
  trafficmultiplier: uint
}


Data Providers: Oracle registry for trusted metrics sources

{
  provider: principal,
  providername: string,
  reputationscore: uint,
  isactive: bool
}


 Core Functions

 Administrative Functions
initializepricingtiers()`: Set up default weather pricing conditions
registerprovider(principal, name)`: Register trusted data oracle
createroute(origin, destination, distance)`: Add new route to system
deactivateroute(routeid)`: Disable pricing on a route

 Operational Functions
updatemetrics(routeid, drivers, passengers, traffic, weather)`: Submit realtime data from oracles
calculatefare(routeid)`: Compute current fare with all multipliers applied

 Query Functions
getroute(routeid)`: Retrieve route information
getroutemetrics(routeid)`: Get current supply, demand, weather, traffic
getpricehistory(routeid, timestamp)`: Access historical pricing data
getsupplydemandratio(routeid, timestamp)`: Query market ratio history
getpricingtier(weather)`: Check weatherbased multiplier
getproviderinfo(provider)`: Verify data provider credentials
getroutecounter()`: Get total routes created

 Installation & Setup

 Requirements
 Clarinet v2.0+
 Stacks testnet or mainnet account
 Data provider infrastructure (oracles for metrics)

 Installation
bash
 Clone repository
git clone <repositoryurl>
cd flexfarecontracts

 Install dependencies
clarinet install

 Validate contract
clarinet check


 Testing
bash
 Run test suite
clarinet test

 Debug in console
clarinet console

 Simulate pricing scenarios
(contractcall? .flexfare calculatefare u1)


 Deployment
bash
 Deploy to testnet
clarinet deploy testnet

 Deploy to mainnet
clarinet deploy mainnet


 Usage Guide

 1. Initialize System
clarity
(contractcall? .flexfare initializepricingtiers)
;; Activates default weather pricing: clear, rainy, snowy, stormy


 2. Register Data Provider
clarity
(contractcall? .flexfare registerprovider 'SP_ORACLE_ADDRESS "Weather Service Inc")
;; Register trusted oracle for metrics submissions


 3. Create Routes
clarity
(contractcall? .flexfare createroute "Downtown" "Airport" u25)
;; Create 25unit distance route: returns routeid u1


 4. Update Metrics (from Provider)
clarity
(contractcall? .flexfare updatemetrics u1 u45 u120 u65 "rainy")
;; 45 drivers, 120 passengers, 65% traffic, rainy weather
;; Updates market conditions for price calculation


 5. Calculate Dynamic Fare
clarity
(contractcall? .flexfare calculatefare u1)
;; Returns calculated fare considering all multipliers
;; Stores pricing breakdown in price history


 6. Query Historical Data
clarity
(contractcall? .flexfare getpricehistory u1 u12345)
;; Retrieve pricing breakdown for audit trail

(contractcall? .flexfare getsupplydemandratio u1 u12345)
;; Check market ratio at specific time


 7. Deactivate Route (if needed)
clarity
(contractcall? .flexfare deactivateroute u1)
;; Disable pricing calculations on inactive routes


 Configuration Parameters

| Parameter | Value | Description |
||||
| BASEFARE | 10,000,000 microSTX | Starting fare amount |
| MINFARE | 5,000,000 microSTX | Minimum allowed fare |
| MAXFARE | 100,000,000 microSTX | Maximum allowed fare |
| MINMULTIPLIER | 0.5x (5000) | Lowest multiplier (basis points) |
| MAXMULTIPLIER | 3.0x (30000) | Highest multiplier (basis points) |
| DATAFRESHNESS | 100 blocks | Oracle data validity window |

 Error Codes

| Code | Error | Description |
||||
| u100 | ERRNOTAUTHORIZED | Insufficient permissions for operation |
| u101 | ERRINVALIDFARE | Calculated fare outside allowed range |
| u102 | ERRINVALIDMETRICS | Metrics data fails validation |
| u103 | ERRROUTENOTFOUND | Route ID does not exist |
| u104 | ERRNODRIVERS | Insufficient drivers for ratio calculation |
| u105 | ERRINVALIDMULTIPLIER | Multiplier exceeds bounds |
| u106 | ERRDATASTALE | Oracle data exceeds freshness threshold |

 Security Features

✅ Oracle Authentication: Only registered providers can submit metrics
✅ Data Validation: Strict boundary checks on all inputs (drivers, passengers, traffic)
✅ Fare Boundaries: Pricing limited between MIN and MAX bounds
✅ Data Freshness: Stale data detected and rejected to prevent manipulation
✅ Immutable Audit Trail: Complete pricing history on blockchain for disputes
✅ Authorization Controls: Route management restricted to contract owner
✅ NonTuring Complete: Clarity's predictability eliminates reentrancy risks
✅ Transparent Calculations: Every multiplier independently auditable

 Pricing Examples

 Scenario 1: Standard Conditions
 Base Fare: 10 STX
 50 drivers, 50 passengers (1:1 ratio) → 1.0x multiplier
 Clear weather → 1.0x multiplier
 No traffic → 1.0x multiplier
 Final Fare: 10 STX

 Scenario 2: Peak Demand
 Base Fare: 10 STX
 20 drivers, 200 passengers (10:1 ratio) → 3.0x multiplier (capped)
 Rainy weather → 1.2x multiplier
 80% traffic → 1.16x multiplier
 Final Fare: ~42 STX

 Scenario 3: Favorable Conditions
 Base Fare: 10 STX
 100 drivers, 20 passengers (0.2:1 ratio) → 0.5x multiplier (floored)
 Clear weather → 1.0x multiplier
 No traffic → 1.0x multiplier
 Final Fare: 5 STX (MIN_FARE floor)

 Advanced Features

 Provider Reputation System
 All data providers registered with reputation scores
 Quality scores tracked for oracle performance
 Enables future weighting of provider data
 Foundation for DAO governance of oracle network

 Temporal Analysis
 Complete supplydemand ratio history
 Track market evolution across time blocks
 Identify peak demand periods
 Optimize driver/rider matching

 Pricing Transparency
 Detailed price history with component breakdown
 Public query access to all pricing factors
 Enables users to understand price justification
 Prevents hidden surcharges or manipulation

 Future Enhancements

 Weighted oracle averaging for multiple data sources
 Surge multiplier caps for emergency situations
 Machine learning pricing models (offchain)
 Multiroute optimization for batch rides
 Dynamic pricing tier adjustment via governance
 Integration with external weather APIs
 Realtime congestion pricing updates
 Driver incentive programs tied to supply optimization

 License

MIT License  See LICENSE file for details

 Support & Community

For bug reports, feature requests, or contributions:
 Open an issue on the GitHub repository
 Submit pull requests with improvements
 Engage in community discussions
