# Assistive Technology and Equipment Management System

A comprehensive blockchain-based system for managing assistive technology devices, accessibility accommodations, and disability support services using Clarity smart contracts on the Stacks blockchain.

## Overview

This system provides a transparent, secure, and decentralized platform for:

- **Device Management**: Track assistive technology devices, their maintenance schedules, and repair history
- **Equipment Loans**: Manage lending of assistive devices with automated tracking and return schedules
- **Accommodation Requests**: Handle accessibility accommodation requests with approval workflows
- **Funding Allocation**: Transparent management and allocation of disability support service funding
- **Service Provider Network**: Secure sharing of accommodation needs across authorized service providers

## Smart Contracts

### 1. Device Registry (`device-registry.clar`)
- Registers and tracks all assistive technology devices
- Manages device specifications, ownership, and status
- Handles device maintenance schedules and repair history

### 2. Loan Manager (`loan-manager.clar`)
- Manages equipment loan requests and approvals
- Tracks loan periods, extensions, and returns
- Handles late return penalties and device availability

### 3. Accommodation System (`accommodation-system.clar`)
- Processes accessibility accommodation requests
- Manages approval workflows and status tracking
- Links accommodations to specific users and service providers

### 4. Funding Allocator (`funding-allocator.clar`)
- Manages funding pools for disability support services
- Handles budget allocation and expense tracking
- Provides transparent reporting on fund usage

### 5. Provider Network (`provider-network.clar`)
- Manages authorized service providers
- Handles secure sharing of accommodation information
- Tracks provider performance and user feedback

## Key Features

### Security & Privacy
- Role-based access control for different user types
- Encrypted storage of sensitive accommodation data
- Audit trails for all system interactions

### Transparency
- Public funding allocation records
- Device availability and maintenance status
- Provider performance metrics

### Automation
- Automated maintenance reminders
- Loan return notifications
- Budget allocation workflows

### Integration
- Cross-contract communication for seamless workflows
- Event-driven architecture for real-time updates
- Standardized data formats for interoperability

## User Roles

- **Users**: Individuals requiring assistive technology and accommodations
- **Providers**: Service providers offering support and equipment
- **Administrators**: System administrators managing the platform
- **Funders**: Organizations providing financial support

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for blockchain interaction

### Installation
\`\`\`bash
npm install
clarinet check
clarinet test
\`\`\`

### Testing
\`\`\`bash
npm test
\`\`\`

### Deployment
\`\`\`bash
clarinet deploy --testnet
\`\`\`

## Contract Interactions

### Device Registration
```clarity
(contract-call? .device-registry register-device 
  "Wheelchair Model X" 
  "mobility" 
  u50000)
