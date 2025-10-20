# 🏦 Microfinance Lending Platform (Clarity Smart Contract)

### File: `microfinance-lending-platform.clar`

## Overview

The **Microfinance Lending Platform** is a decentralized smart contract built on the **Stacks blockchain**. It provides a secure and transparent system for **microfinance lending**, **loan tracking**, **credit scoring**, and **repayment verification**.

This contract enables **borrowers**, **lenders**, and **administrators** to interact in a trustless environment — ensuring loans are issued, disbursed, and repaid under verifiable and auditable conditions.

---

## ⚙️ Key Features

* **Borrower and Lender Registration**
  Borrowers and microfinance institutions can register on the platform with verified identities.

* **Credit Scoring System**
  Borrowers have credit scores that determine loan eligibility and borrowing limits.

* **Loan Lifecycle Management**
  Includes loan request, approval, disbursement, repayment, and default tracking.

* **Repayment Verification**
  Each repayment is logged with timestamps and recorded for accountability.

* **Administrative Oversight**
  The platform administrator can verify borrowers/lenders, update credit scores, and manage platform-level governance.

* **Fund Pooling and Disbursement**
  Verified lenders can fund a lending pool, from which approved loans are disbursed.

---

## 🧩 Data Structures

### 1. **Constants**

| Constant                   | Description                                      |
| -------------------------- | ------------------------------------------------ |
| `ERR_UNAUTHORIZED`         | Unauthorized action error.                       |
| `ERR_NOT_FOUND`            | Record not found.                                |
| `ERR_INVALID_STATE`        | Operation invalid due to current state.          |
| `ERR_INSUFFICIENT_FUNDS`   | Not enough STX to complete an action.            |
| `ERR_INVALID_INPUT`        | Input validation failed.                         |
| `ERR_DUPLICATE_ENTRY`      | Entity already exists.                           |
| `ERR_AMOUNT_EXCEEDS_LIMIT` | Payment exceeds outstanding amount.              |
| `ERR_CREDIT_SCORE_TOO_LOW` | Borrower’s credit score below minimum threshold. |

| Constant           | Purpose                                                            |
| ------------------ | ------------------------------------------------------------------ |
| `LENDER_TYPES`     | Defines microfinance organization, investor, and auditor roles.    |
| `LOAN_STATUS`      | Defines loan states: pending, approved, active, repaid, defaulted. |
| `MAX_LOAN_AMOUNT`  | Maximum permissible loan (100M STX).                               |
| `MIN_CREDIT_SCORE` | Minimum acceptable borrower score (300).                           |

---

### 2. **Data Variables**

| Variable               | Type      | Description                               |
| ---------------------- | --------- | ----------------------------------------- |
| `platform-admin`       | principal | Administrator of the platform.            |
| `loan-counter`         | uint      | Tracks the total number of loans created. |
| `total-loans-issued`   | uint      | Number of loans issued.                   |
| `total-loans-repaid`   | uint      | Number of loans fully repaid.             |
| `total-platform-funds` | uint      | Total STX available for lending.          |
| `repayment-counter`    | uint      | Counter for repayment records.            |

---

### 3. **Data Maps**

#### `microfinance-lenders`

Stores registered lenders with fields like:

* `lender-type`
* `verified`
* `active`
* `name`
* `created-at`

#### `borrower-profiles`

Contains borrower details:

* `credit-score`
* `total-borrowed`
* `total-repaid`
* `active-loans`
* `verified`

#### `microfinance-loans`

Tracks loans:

* `borrower`, `lender`, `principal-amount`, `interest-rate`
* `status`, `loan-purpose`, `created-at`, `updated-at`

#### `repayment-records`

Stores repayment logs per loan:

* `{loan-id, payment-id}`
* `amount`
* `timestamp`

---

## 🧮 Core Functionalities

### 1. **Lender Management**

* `register-microfinance-lender(lender-type, name)`
  Registers a lender entity. Requires valid input and unique registration.

* `verify-microfinance-lender(lender)`
  Admin-only action to verify a lender.

* `activate-microfinance-lender(lender)`
  Admin activates a verified lender to start lending.

---

### 2. **Borrower Management**

* `register-borrower(name, initial-credit-score)`
  Registers a new borrower with a valid name and credit score.

* `verify-borrower(borrower)`
  Admin-only verification of borrower identity.

* `update-borrower-credit-score(borrower, new-score)`
  Allows admin to adjust credit scores post-repayment behavior.

---

### 3. **Loan Lifecycle**

* `request-microfinance-loan(lender, amount, interest-rate, purpose)`
  Borrower requests a loan; system checks eligibility and credit score.

* `approve-microfinance-loan(loan-id)`
  Lender approves the pending loan if funds are available.

* `disburse-microfinance-loan(loan-id)`
  Lender activates and disburses the approved loan to the borrower.

* `make-loan-repayment(loan-id, amount)`
  Borrower repays part or all of the loan; repayment is logged and verified.

* `mark-loan-defaulted(loan-id)`
  Lender marks a loan as defaulted after repayment failure.

---

### 4. **Platform Management**

* `fund-lending-pool(amount)`
  Verified lenders can deposit STX into the lending pool.

* `transfer-platform-admin(new-admin)`
  Transfers administrative control to another principal.

---

## 🔍 Read-Only Functions

| Function                         | Purpose                                  |
| -------------------------------- | ---------------------------------------- |
| `get-lender(lender)`             | Retrieve lender details.                 |
| `get-borrower-profile(borrower)` | Retrieve borrower profile.               |
| `get-loan(loan-id)`              | Retrieve details of a specific loan.     |
| `get-total-loans-issued()`       | Returns total issued loans.              |
| `get-total-loans-repaid()`       | Returns total repaid loans.              |
| `get-total-platform-funds()`     | Returns total STX held in platform pool. |

---

## 🔒 Security and Validation

* **Access Control:**

  * Admin-only functions for verification and governance.
  * Borrowers and lenders can only act on their own loans.

* **Input Validation:**
  String length, STX amounts, and credit scores are validated to prevent abuse.

* **State Integrity:**
  Transactions must align with loan status (pending → approved → active → repaid/defaulted).

* **Fund Security:**
  All transfers occur via `stx-transfer?` ensuring atomic and auditable transactions.

---

## 🧠 Example Workflow

1. **Lender Registration** → Admin verifies and activates lender.
2. **Borrower Registration** → Admin verifies borrower.
3. **Lender Funds Pool** → Deposits STX to lending contract.
4. **Borrower Requests Loan** → Must meet credit score threshold.
5. **Lender Approves Loan** → Confirms availability and risk.
6. **Disbursement** → Funds released, loan becomes active.
7. **Repayment** → Borrower makes repayments until full amount covered.
8. **Completion** → Loan marked as repaid or defaulted.

---

## 🧾 Error Handling Summary

| Code   | Meaning                                         |
| ------ | ----------------------------------------------- |
| `u100` | Unauthorized access                             |
| `u101` | Entity not found                                |
| `u102` | Invalid loan or borrower state                  |
| `u103` | Insufficient platform funds                     |
| `u104` | Invalid input                                   |
| `u105` | Duplicate registration                          |
| `u106` | Payment exceeds owed amount                     |
| `u107` | Borrower’s credit score below minimum threshold |

---

## 🧑‍💼 Roles

| Role               | Description                                           |
| ------------------ | ----------------------------------------------------- |
| **Platform Admin** | Manages verifications, credit scores, and governance. |
| **Lenders**        | Provide loan capital and approve/disburse loans.      |
| **Borrowers**      | Request and repay loans.                              |
| **Auditors**       | (Optional) May verify system compliance externally.   |

---

## 📜 License

This smart contract is open for educational, non-commercial, and testing purposes.
Developers may adapt and deploy with attribution to the author.
