# Immunization Chain: Decentralized Vaccine Distribution & Cold Chain Management

## Overview

Immunization Chain is a blockchain-based smart contract system designed to manage end-to-end vaccine lifecycle operations. Built on the Stacks blockchain using Clarity, this contract provides transparent, immutable tracking of vaccine inventory, patient immunization records, cold chain compliance, and healthcare provider authorization.

## Key Features

### Vaccine Inventory Management
- Register and track vaccine batches with manufacturing metadata
- Monitor available doses and batch status
- Enforce expiration date compliance
- Track storage conditions and temperature requirements

### Patient Immunization Records
- Maintain comprehensive vaccination history for patients
- Track dose sequences and administration timestamps
- Record adverse events and medical contraindications
- Enforce dosing intervals and maximum dose limits

### Cold Chain Monitoring
- Register cold storage facilities with capacity tracking
- Monitor temperature readings and violations
- Automatically flag compromised batches
- Ensure storage temperature compliance (-70°C to 8°C)

### Healthcare Provider Authorization
- Register authorized healthcare providers with credentials
- Verify professional credentials and expiration dates
- Restrict sensitive operations to authorized providers only

## Technical Specifications

### Constants

**Temperature Requirements:**
- Minimum safe storage temperature: -70°C
- Maximum safe storage temperature: 8°C

**Immunization Schedule:**
- Minimum interval between doses: 21 days
- Maximum doses allowed per patient: 4

**Safety Thresholds:**
- Maximum temperature violations before batch compromise: 2

## Error Codes

| Code | Description |
|------|-------------|
| u100 | Unauthorized access |
| u101 | Invalid batch data |
| u102 | Batch already exists |
| u103 | Batch not found |
| u104 | Insufficient stock |
| u105 | Invalid patient ID |
| u106 | Already vaccinated |
| u107 | Temperature violation |
| u108 | Batch expired |
| u109 | Invalid location |
| u110 | Dose limit reached |
| u111 | Insufficient interval between doses |
| u112 | Admin privileges required |
| u113 | Invalid input |
| u114 | Invalid date |
| u115 | Invalid capacity |

## Core Functions

### Administrative Functions

#### transfer-admin-rights
Transfers system administrative privileges to a new principal address.

**Parameters:**
- `new-administrator` (principal): Address of new system administrator

**Access:** System administrator only

#### register-healthcare-provider
Registers a healthcare provider with professional credentials.

**Parameters:**
- `provider-address` (principal): Provider's blockchain address
- `specialty` (string-ascii 25): Medical specialty
- `institution` (string-ascii 100): Affiliated institution
- `license-expiration` (uint): Credential expiration timestamp

**Access:** System administrator only

#### establish-storage-facility
Creates a new cold storage facility in the network.

**Parameters:**
- `facility-identifier` (string-ascii 100): Unique facility identifier
- `facility-address` (string-ascii 200): Physical address
- `storage-capacity` (uint): Maximum storage capacity

**Access:** System administrator only

### Vaccine Management Functions

#### register-vaccine-batch
Registers a new vaccine batch with complete manufacturing details.

**Parameters:**
- `batch-identifier` (string-ascii 32): Unique batch identifier
- `manufacturer` (string-ascii 50): Manufacturer name
- `brand` (string-ascii 50): Vaccine brand name
- `production-timestamp` (uint): Manufacturing date
- `expiration-timestamp` (uint): Expiration date
- `dose-quantity` (uint): Number of doses in batch
- `storage-temp` (int): Required storage temperature
- `storage-facility` (string-ascii 100): Storage facility identifier

**Access:** Authorized healthcare providers only

**Validations:**
- Batch identifier must be unique
- Expiration date must be in the future
- Expiration date must be after production date
- Storage temperature must be within safe range
- Dose quantity must be positive

#### modify-batch-status
Updates the operational status of a vaccine batch.

**Parameters:**
- `batch-identifier` (string-ascii 32): Batch identifier
- `updated-status` (string-ascii 25): New status label

**Access:** Authorized healthcare providers only

#### record-temperature-violation
Records a temperature violation incident for cold chain tracking.

**Parameters:**
- `batch-identifier` (string-ascii 32): Affected batch identifier
- `measured-temperature` (int): Temperature reading

**Access:** Authorized healthcare providers only

**Behavior:**
- Increments violation count for the batch
- Automatically marks batch as "compromised" if violations exceed threshold

### Immunization Functions

#### record-vaccine-administration
Administers a vaccine dose and creates a permanent immunization record.

**Parameters:**
- `patient-identifier` (string-ascii 32): Unique patient identifier
- `batch-identifier` (string-ascii 32): Vaccine batch identifier
- `administration-location` (string-ascii 100): Location of administration

**Access:** Authorized healthcare providers only

**Validations:**
- Batch must exist and be active
- Batch must have available doses
- Batch must not be expired
- Patient must not exceed maximum dose limit
- Minimum interval must have passed since last dose (if applicable)

**Behavior:**
- Decrements available doses in batch inventory
- Creates or updates patient immunization record
- Records administration details including timestamp, provider, and location
- Calculates next scheduled dose date

### Query Functions

#### query-batch-details
Retrieves complete information about a vaccine batch.

**Parameters:**
- `batch-identifier` (string-ascii 32): Batch identifier

**Returns:** Batch data including manufacturer, dates, doses, temperature, status, and violations

#### query-patient-immunization-record
Retrieves a patient's complete immunization history.

**Parameters:**
- `patient-identifier` (string-ascii 32): Patient identifier

**Returns:** Complete dose history, dose count, adverse events, and contraindications

#### query-facility-details
Retrieves cold storage facility information.

**Parameters:**
- `facility-identifier` (string-ascii 100): Facility identifier

**Returns:** Facility address, capacity information, and temperature readings

#### check-batch-eligibility
Validates if a vaccine batch meets safety and availability criteria.

**Parameters:**
- `batch-identifier` (string-ascii 32): Batch identifier

**Returns:** Boolean indicating eligibility status

**Criteria:**
- Batch status must be "active"
- Must have available doses
- Must not be expired
- Temperature violations must not exceed threshold

#### verify-provider-authorization
Checks if a healthcare provider has valid credentials.

**Parameters:**
- `provider` (principal): Provider's address

**Returns:** Boolean indicating authorization status

#### get-system-administrator
Returns the current system administrator address.

**Returns:** Principal address of system administrator

## Data Structures

### Vaccine Inventory
Stores comprehensive batch information:
- Manufacturing metadata (manufacturer, brand, dates)
- Inventory status (available doses, status)
- Quality control (temperature, violations)
- Location tracking

### Immunization Records
Maintains patient vaccination history:
- Dose history (up to 10 doses)
- Administration details (batch, timestamp, provider, location)
- Dose scheduling information
- Adverse events (up to 5 events)
- Medical contraindications

### Authorized Providers
Registry of healthcare providers:
- Medical specialty
- Affiliated institution
- Credential expiration date

### Cold Storage Locations
Facility information:
- Physical address
- Capacity tracking (maximum and occupied)
- Temperature readings history (up to 100 readings)

## Security Features

1. **Role-Based Access Control:** Functions restricted based on admin or provider authorization
2. **Credential Verification:** Healthcare providers must have valid, unexpired credentials
3. **Data Validation:** Comprehensive input validation for all parameters
4. **Immutable Records:** All immunization records are permanent and tamper-proof
5. **Cold Chain Compliance:** Automatic monitoring and flagging of temperature violations

## Usage Examples

### Registering a Vaccine Batch
```clarity
(contract-call? .immunization-chain register-vaccine-batch
    "BATCH001"
    "Pharma Corp"
    "VaxPro"
    u1700000000
    u1800000000
    u1000
    -20
    "Central Cold Storage")
```

### Recording Vaccine Administration
```clarity
(contract-call? .immunization-chain record-vaccine-administration
    "PATIENT123"
    "BATCH001"
    "Downtown Clinic")
```

### Checking Batch Eligibility
```clarity
(contract-call? .immunization-chain check-batch-eligibility "BATCH001")
```

## Best Practices

1. **Always verify provider authorization** before attempting protected operations
2. **Check batch eligibility** before administering vaccines
3. **Monitor temperature violations** regularly to ensure cold chain integrity
4. **Validate patient dosing intervals** to maintain immunization schedule compliance
5. **Keep provider credentials current** to avoid authorization failures

## Limitations

- Maximum 10 doses in patient history
- Maximum 5 adverse events per patient
- Maximum 100 temperature readings per facility
- Maximum 4 doses per patient across all vaccines
- String length restrictions on all text fields