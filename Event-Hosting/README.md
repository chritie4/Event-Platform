# Virtual Event Management Platform

A decentralized smart contract built on Stacks blockchain for managing virtual events with integrated ticketing, automated refund processing, access control, event ratings, and organizer reputation tracking.

## Overview

This smart contract enables event organizers to create and manage virtual events while providing attendees with a secure, transparent ticketing system. The platform handles ticket purchases, refunds, access control, and post-event feedback mechanisms.

## Features

### Core Functionality
- Create and manage virtual events with customizable parameters
- Purchase tickets with automated payment distribution
- Request refunds before event start (within refund deadline)
- Cancel events as organizer
- Mark events as completed after conclusion
- Submit ratings and reviews for attended events
- Update meeting links for active events

### Platform Features
- Automated platform commission collection
- Organizer reputation system with averaged ratings
- Real-time capacity tracking
- Refund eligibility verification
- Access control based on ticket ownership
- Emergency withdrawal mechanism for contract owner

### Security Features
- Input validation for all user inputs
- Authorization checks on privileged functions
- Price range validation to prevent overflow
- Time-based access controls
- Refund deadline enforcement

## Contract Structure

### Constants

#### Error Constants
- ERR-OWNER-ONLY (u100): Unauthorized contract owner operation
- ERR-NOT-FOUND (u101): Resource not found
- ERR-UNAUTHORIZED-ACCESS (u102): Unauthorized access attempt
- ERR-EVENT-NOT-ACTIVE (u103): Event is not in active status
- ERR-EVENT-FULL (u104): Event has reached maximum capacity
- ERR-INSUFFICIENT-PAYMENT (u105): Payment amount is insufficient
- ERR-ALREADY-REGISTERED (u106): User already has a ticket
- ERR-REFUND-NOT-ALLOWED (u107): Refund conditions not met
- ERR-EVENT-STARTED (u108): Event has already started
- ERR-INVALID-TIME (u109): Invalid time parameter
- ERR-INVALID-CAPACITY (u110): Invalid capacity value
- ERR-INVALID-RATING (u111): Rating value out of range
- ERR-EVENT-NOT-COMPLETED (u112): Event has not been completed
- ERR-ALREADY-RATED (u113): User has already rated this event
- ERR-INVALID-FEE-PERCENTAGE (u114): Fee percentage exceeds maximum
- ERR-INVALID-INPUT (u115): Invalid input parameter
- ERR-INVALID-AMOUNT (u116): Invalid amount value
- ERR-EMPTY-STRING (u117): Required string is empty

#### Configuration Constants
- contract-owner-address: Address of contract deployer
- max-price-limit: Maximum allowed ticket price (1,000,000,000 microSTX)
- max-fee-percentage: Maximum platform fee (1000 basis points = 10%)
- min-rating-value: Minimum rating score (1)
- max-rating-value: Maximum rating score (5)
- fee-basis-points-divisor: Divisor for fee calculation (10,000)

#### Event Status Values
- event-status-active (u1): Event is active and accepting tickets
- event-status-cancelled (u2): Event has been cancelled
- event-status-completed (u3): Event has concluded

## Data Structures

### Event Registry
Stores complete event information including organizer, timing, pricing, capacity, and status.

### Ticket Registry
Tracks ticket ownership, purchase time, access status, and refund status for each attendee.

### Organizer Profile
Maintains organizer statistics including events created, total revenue, average rating, and total ratings received.

### Event Feedback
Stores ratings and reviews submitted by attendees after event completion.

## Public Functions

### create-virtual-event
Creates a new virtual event with specified parameters.

Parameters:
- event-title: Title of the event (max 100 characters)
- event-description: Description of the event (max 500 characters)
- scheduled-start-time: Block height when event starts
- scheduled-end-time: Block height when event ends
- ticket-cost: Price per ticket in microSTX
- maximum-attendee-capacity: Maximum number of attendees
- refund-cutoff-time: Last block height for refund requests
- virtual-meeting-url: URL for virtual meeting (max 200 characters)

Returns: Event ID (uint)

### purchase-event-ticket
Purchases a ticket for a specified event.

Parameters:
- event-id: ID of the event to purchase ticket for

Returns: Boolean success indicator

### request-ticket-refund
Requests a refund for a purchased ticket.

Parameters:
- event-id: ID of the event to refund ticket for

Returns: Boolean success indicator

### cancel-scheduled-event
Cancels an active event (organizer only).

Parameters:
- event-id: ID of the event to cancel

Returns: Boolean success indicator

### mark-event-completed
Marks an event as completed after it ends (organizer only).

Parameters:
- event-id: ID of the event to mark as completed

Returns: Boolean success indicator

### submit-event-rating
Submits a rating and review for a completed event (attendees only).

Parameters:
- event-id: ID of the event to rate
- rating-score: Rating value (1-5)
- review-text: Review text (max 200 characters)

Returns: Boolean success indicator

### update-virtual-meeting-link
Updates the meeting link for an active event (organizer only).

Parameters:
- event-id: ID of the event to update
- updated-meeting-url: New meeting URL (max 200 characters)

Returns: Boolean success indicator

### adjust-platform-commission
Adjusts the platform commission rate (owner only).

Parameters:
- new-commission-basis-points: New commission in basis points (max 1000)

Returns: Boolean success indicator

### execute-emergency-withdrawal
Withdraws funds from contract in emergency situations (owner only).

Parameters:
- withdrawal-amount: Amount to withdraw in microSTX

Returns: Boolean success indicator

## Read-Only Functions

### get-event-details
Retrieves complete information about an event.

### get-ticket-info
Retrieves ticket information for a specific attendee.

### get-organizer-profile
Retrieves organizer statistics and reputation.

### get-event-feedback-details
Retrieves rating and review for a specific attendee.

### check-event-active-status
Checks if an event is currently active.

### verify-ticket-ownership
Verifies if an address owns a valid ticket.

### check-refund-eligibility
Checks if a ticket is eligible for refund.

### get-current-platform-fee
Returns the current platform commission rate.

### compute-platform-commission
Calculates platform fee for a given ticket amount.

### get-remaining-capacity
Returns remaining available spots for an event.