# Tourism Analytics and Management Platform Contract

A comprehensive blockchain-based smart contract solution for tourism businesses to manage visitor experiences, track capacity metrics, collect feedback, administer loyalty programs, and generate business intelligence analytics.

## Overview

This Clarity smart contract provides tourism operators with a decentralized platform to register destinations, log visits, monitor real-time occupancy, implement rating systems, award loyalty points, and aggregate performance data for informed decision-making.

## Features

### Core Functionality

- **Destination Management**: Register and manage tourism destinations with detailed metadata including name, category, location, entry fees, and capacity limits
- **Visit Recording**: Log visitor check-ins with duration tracking, payment processing, and review collection
- **Occupancy Tracking**: Real-time monitoring of current occupancy levels against maximum capacity
- **Rating System**: Five-star rating collection with automatic average calculation
- **Loyalty Program**: Automated points allocation based on visit quality and frequency
- **Analytics Aggregation**: Daily and monthly performance metrics per destination
- **Emergency Controls**: Owner-initiated shutdown and reactivation of all destinations

### Visitor Features

- Profile tracking with visit history and spending analytics
- Loyalty points accumulation with tier classification (Bronze, Silver, Gold, Platinum)
- Review submission capabilities
- Verified visitor status

### Business Intelligence

- Platform-wide statistics (total visitors, destinations, revenue)
- Destination-specific analytics reports
- Occupancy rate calculations
- Popularity scoring algorithms
- Revenue per visit metrics
- Daily and monthly aggregated data

## Technical Specifications

### Constants

- Maximum destinations: 100
- Maximum entry fee: 1,000,000 units
- Maximum visit duration: 86,400 blocks
- Loyalty points (premium): 10 points
- Loyalty points (standard): 5 points
- Blocks per day: 144
- Minimum rating for premium points: 3 stars

### Error Codes

- ERR-UNAUTHORIZED-ACCESS (u100): Caller lacks required permissions
- ERR-INVALID-DESTINATION-DATA (u101): Destination data validation failed
- ERR-INVALID-VISITOR-DATA (u102): Visitor data validation failed
- ERR-RATING-OUT-OF-RANGE (u103): Rating must be between 1 and 5
- ERR-DUPLICATE-ENTRY (u104): Entry already exists
- ERR-NOT-FOUND (u105): Resource not found
- ERR-INVALID-NUMBER (u106): Numeric value out of valid range
- ERR-CAPACITY-EXCEEDED (u107): Destination at maximum capacity

## Public Functions

### Owner Functions

#### create-destination
Creates a new tourism destination.

**Parameters:**
- name (string-ascii 100): Destination name
- category (string-ascii 50): Category classification
- location (string-ascii 100): Geographic location
- entry-fee (uint): Cost per visit
- max-capacity (uint): Maximum concurrent visitors

**Returns:** Destination ID on success

**Access:** Contract owner only

#### set-destination-status
Updates the operational status of a destination.

**Parameters:**
- destination-id (uint): Target destination
- is-active (bool): New status

**Access:** Contract owner only

#### verify-visitor
Grants verified status to a visitor account.

**Parameters:**
- visitor-address (principal): Visitor to verify

**Access:** Contract owner only

#### shutdown-all-destinations
Emergency function to deactivate all registered destinations.

**Access:** Contract owner only

#### reactivate-all-destinations
Reactivates all previously shutdown destinations.

**Access:** Contract owner only

### Visitor Functions

#### record-visit
Records a visitor experience with automated analytics updates.

**Parameters:**
- destination-id (uint): Destination visited
- duration (uint): Length of visit in blocks
- rating (uint): Rating from 1 to 5
- review (optional string-ascii 500): Written review

**Returns:** Visit ID on success

**Validations:**
- Destination must be active
- Rating must be between 1 and 5
- Duration must not exceed maximum
- Capacity must not be exceeded
- Review must be valid length if provided

**Side Effects:**
- Updates destination statistics
- Updates visitor profile
- Awards loyalty points
- Increments platform metrics
- Records daily analytics

#### checkout-visitor
Processes visitor departure and decrements occupancy.

**Parameters:**
- destination-id (uint): Destination to checkout from

## Read-Only Functions

### get-destination
Retrieves complete destination information.

**Parameters:**
- destination-id (uint): Destination to query

**Returns:** Optional destination data tuple

### get-visitor-profile
Retrieves visitor profile data.

**Parameters:**
- visitor-address (principal): Visitor to query

**Returns:** Optional visitor profile tuple

### get-visit-record
Retrieves a specific visit record.

**Parameters:**
- visit-id (uint): Visit to query

**Returns:** Optional visit record tuple

### get-daily-analytics
Retrieves daily analytics for a destination.

**Parameters:**
- day-id (uint): Day identifier
- destination-id (uint): Target destination

**Returns:** Optional daily analytics tuple

### get-monthly-report
Retrieves monthly report for a destination.

**Parameters:**
- year (uint): Report year (must be after 2020)
- month (uint): Report month (1-12)
- destination-id (uint): Target destination

**Returns:** Optional monthly report tuple

### get-platform-stats
Retrieves platform-wide statistics.

**Returns:** Tuple containing total visitors, destinations, revenue, and ID counters

### get-occupancy-rate
Calculates current occupancy as a percentage.

**Parameters:**
- destination-id (uint): Target destination

**Returns:** Occupancy percentage (0-100)

### get-loyalty-tier
Determines visitor loyalty tier based on accumulated points.

**Parameters:**
- visitor-address (principal): Visitor to evaluate

**Returns:** String indicating tier: "bronze", "silver", "gold", or "platinum"

**Tier Thresholds:**
- Bronze: 0-19 points
- Silver: 20-49 points
- Gold: 50-99 points
- Platinum: 100+ points

### get-popularity-score
Calculates popularity score for destination ranking.

**Parameters:**
- destination-id (uint): Target destination

**Returns:** Calculated popularity score

**Formula:** (visits × 3) + (avg_rating × 2) + (revenue / 1000)

### get-visit-count
Retrieves total visit count for a destination.

**Parameters:**
- destination-id (uint): Target destination

**Returns:** Total number of visits

### get-analytics-report
Generates comprehensive analytics report for a destination.

**Parameters:**
- destination-id (uint): Target destination

**Returns:** Tuple containing destination data, occupancy rate, popularity score, and average revenue per visit

## Data Structures

### Destination Record
- name: Destination name
- category: Classification category
- location: Geographic location
- entry-fee: Cost per visit
- max-capacity: Maximum concurrent visitors
- current-occupancy: Current visitor count
- total-visits: Lifetime visit count
- total-revenue: Lifetime revenue
- avg-rating: Average rating score
- rating-count: Number of ratings received
- is-active: Operational status
- created-at: Block height of creation

### Visitor Profile
- visit-count: Total visits made
- total-spent: Lifetime spending
- favorite-categories: List of preferred categories
- last-visit: Block height of most recent visit
- loyalty-points: Accumulated reward points
- is-verified: Verification status

### Visit Record
- visitor: Visitor principal
- destination-id: Destination visited
- check-in: Block height of check-in
- duration: Visit length in blocks
- amount-paid: Fee paid
- rating: Rating given
- review: Optional written review

### Daily Analytics
- visitor-count: Number of visitors
- revenue: Total revenue
- avg-duration: Average visit duration
- avg-rating: Average rating

### Monthly Report
- total-visitors: Visitors for the month
- total-revenue: Revenue for the month
- avg-rating: Average rating for the month
- peak-day: Day with highest traffic

## Usage Examples

### Creating a Destination

```clarity
(contract-call? .tourism-platform create-destination
  "Beach Paradise Resort"
  "Beach Resort"
  "Coastal Region, Bay Area"
  u50000
  u200
)
```

### Recording a Visit

```clarity
(contract-call? .tourism-platform record-visit
  u1
  u1440
  u5
  (some "Amazing experience! Beautiful scenery and excellent service.")
)
```

### Checking Occupancy

```clarity
(contract-call? .tourism-platform get-occupancy-rate u1)
```

### Getting Analytics

```clarity
(contract-call? .tourism-platform get-analytics-report u1)
```

## Security Considerations

- All administrative functions are restricted to the contract owner
- Input validation is performed on all public functions
- Capacity limits are enforced to prevent overbooking
- Rating values are bounded to valid range
- String lengths are validated to prevent buffer issues
- Zero-division protection in average calculations