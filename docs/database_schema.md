# SpendWise Database Schema

The following represents the core entity design modeled for PostgreSQL / Prisma:

```prisma
// Account Table
model Account {
  id            String         @id @default(uuid())
  name          String         // e.g., "Maybank", "Touch 'n Go", "Moomoo"
  type          String         // "BANK" | "EWALLET" | "TRADING"
  balance       Decimal        @default(0.00)
  currency      String         @default("MYR") // Base currency of the account
  fixedDeposits FixedDeposit[]
  transactions  Transaction[]
}

// Fixed Deposit Table (FD)
model FixedDeposit {
  id           String        @id @default(uuid())
  accountId    String
  account      Account       @relation(fields: [accountId], references: [id])
  amount       Decimal
  startDate    DateTime
  expiryDate   DateTime
  interestRate Decimal
  isNotified   Boolean       @default(false) // Tracks if maturity notification was sent
}

// Manual Asset Snapshot (For investment tracking curves)
model AssetSnapshot {
  id           String        @id @default(uuid())
  accountId    String
  amountRaw    Decimal       // Raw foreign currency amount entered
  currency     String        // Currency type at entry
  amountInMYR  Decimal       // Converted base currency value based on historical rate at entry
  createdAt    DateTime      @default(now())
}

// Exchange Rate Cache Table
model ExchangeRate {
  id           String        @id @default(uuid())
  currencyCode String        @unique // e.g., "USD", "SGD"
  rateToMYR    Decimal       // Conversion multiplier to base currency (MYR)
  updatedAt    DateTime      @updatedAt
}

// Transaction Ledger Table
model Transaction {
  id           String        @id @default(uuid())
  accountId    String
  account      Account       @relation(fields: [accountId], references: [id])
  type         String        // "EXPENSE" | "INCOME" | "TRANSFER"
  category     String        // "Food", "Entertainment", "Subscription", "Repayment"
  amount       Decimal
  currency     String        @default("MYR")
  note         String?
  createdAt    DateTime      @default(now())
}

// Split Bill Master Table
model BillSplit {
  id           String        @id @default(uuid())
  totalAmount  Decimal
  description  String
  createdAt    DateTime      @default(now())
  debtors      Debtor[]
}

// Debtor Breakdown Table
model Debtor {
  id           String        @id @default(uuid())
  billSplitId  String
  billSplit    BillSplit     @relation(fields: [billSplitId], references: [id])
  name         String
  amount       Decimal
  isPaid       Boolean       @default(false)
}