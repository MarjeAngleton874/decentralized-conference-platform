## Overview
This PR introduces the event manager smart contract for the decentralized conference platform, enabling transparent ticketing, speaker management, session scheduling, and sponsor coordination for virtual events.

## Changes

### Smart Contract: event-manager.clar
Comprehensive event management (380+ lines) for blockchain-based virtual conferences.

**Core Features:**
- **Event Creation**: Configure conferences with dates, venues, capacity
- **Speaker Management**: Register speakers with profiles and credentials
- **Session Scheduling**: Multi-track sessions with capacity limits
- **Ticketing System**: Blockchain ticket sales with check-in
- **Sponsorship Tiers**: Bronze, Silver, Gold, Platinum levels
- **Attendance Tracking**: Session registration and participation
- **Revenue Management**: Automated payment collection

**Key Functions:**
- `create-event`: Initialize conferences
- `register-speaker`: Speaker onboarding
- `create-session`: Schedule talks/workshops
- `purchase-ticket`: Buy event tickets
- `check-in`: Attendee check-in
- `register-for-session`: Session registration
- `add-sponsor`: Sponsor coordination
- `record-attendance`: Track participation

## Impact
Enables decentralized conference management with transparent ticketing, verifiable attendance, and automated revenue distribution.
