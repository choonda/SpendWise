# Project Proposal: SpendWise

## 1. Project Overview
`SpendWise` is a personal finance and social expense tracking mobile application built on a **Flutter + Supabase (PostgreSQL)** architecture. The project addresses common pain points in traditional budgeting apps, such as **delayed multi-currency conversion**, **rigid asset dashboards**, and **convoluted split-bill tracking among friends**. By leveraging real-time cloud synchronization, automated ledger settlements, and native mobile shortcuts, SpendWise delivers a seamless asset management experience tailored for students and tech-savvy users.

---

## 2. Core Features

### 2.1 Multi-Account Asset Management
* **E-Wallet (Main Expense Account)**: Set as the default payment method. All standard expenses deduct from this account automatically, and friend repayments seamlessly route back here.
* **Bank Accounts & Fixed Deposit (FD) Dashboard**: Displays all fixed deposits on a single, clean overview page. Tracks start dates, expiry dates, interest rates, and principal amounts. Generates push notifications when an FD reaches its maturity date.
* **Trading/Investment Account**: Supports manual input of current total asset values. The system records these periodic entries to plot a dynamic net worth growth curve over time.

### 2.2 Core Ledger & Advanced Queries
* **Quick Log**: Allows rapid transaction logging by selecting categories (e.g., Food, Entertainment, Transport), entering amounts, and adding optional notes.
* **Smart Calendar View**: Features a month-selection dropdown at the top, with the calendar grid displaying daily income/expense summaries. Clicking a specific date drills down to show detailed transactions and allows inline adding, editing, or deleting.
* **Advanced Search & Filtering**: Supports keyword search across transaction notes, combined with multi-select filters for transaction types (Income/Expense/Transfer) and categories.

### 2.3 Advanced Financials & Automation
* **Automated Multi-Currency Conversion**: Integrates a free exchange rate API to sync daily rates to the cloud. When viewing total net worth or investment growth charts, the app dynamically converts foreign currencies into the primary currency (e.g., MYR) while preserving the original currency data in the database.
* **Recurring Transactions**: Supports automated logging for fixed-period expenses (e.g., monthly Spotify/Netflix subscriptions, internet bills) to eliminate repetitive manual logs.
* **Budgeting Controls**: Allows users to set monthly spending limits, visualized via a progress bar on the home screen, with high-visibility alerts when expenditures cross an 80% threshold.

### 2.4 Social Debt Tracker (Split-Bill Management)
* **Bill Splitting**: Logs total bill amounts, merchant/event names, and a list of participating friends along with their respective shares.
* **Repayment Tracking**: A dedicated dashboard showing "who has paid / who hasn't" alongside outstanding amounts at a glance.
* **Automated Ledger Settlement**: Marking a friend's debt as "Paid" automatically updates their status to settled (`isPaid = true`) and **instantly generates a corresponding "Repayment" income transaction credited to the main E-Wallet account**.

### 2.5 Mobile UX Enhancements
* **Home Screen Widgets**: Displays today's spending or monthly budget progress right on the phone's home screen, complete with a one-tap shortcut to the transaction logging page.
* **Quick Actions / Shortcuts**: Long-pressing the app icon opens a quick-access menu to log an expense instantly, bypassing the home screen loading sequence.

---

## 3. Technology Stack & Plugins

| Layer / Module | Technology / Flutter Plugin | Purpose |
| :--- | :--- | :--- |
| **Frontend Framework** | `Flutter (Dart)` | Cross-platform mobile development for high-performance UI rendering. |
| **Backend & Database** | `supabase_flutter` | Handles authentication, PostgreSQL storage, and real-time data listening. |
| **Home Screen Widgets** | `home_widget` | Manages communication and rendering for native Android and iOS widgets. |
| **App Shortcuts** | `quick_actions` | Enables long-press app icon contextual shortcut menus. |
| **Push Notifications** | `firebase_messaging` | Works with Firebase to handle cross-platform FD maturity alerts. |
| **Data Visualization** | `fl_chart` or `syncfusion_flutter_charts` | Renders smooth, responsive asset growth line charts and pie charts. |
| **Exchange Rate API** | `Frankfurter API` or `ExchangeRate-API` | Fetches daily international currency exchange rates. |

---

## 4. Key Workflows

### 4.1 Multi-Currency Graph Conversion Workflow
1. The mobile app requests data to plot the investment growth curve.
2. The system fetches the historical log from the asset snapshot data.
3. The app maps the pre-calculated base currency values directly to the Y-axis and timestamps to the X-axis.
4. Data feeds straight into the `fl_chart` component, rendering a unified base currency (MYR) growth line unaffected by post-entry exchange fluctuations.

### 4.2 Social Debt Settlement Workflow
1. The user flags a debtor's status as settled (`isPaid = true`) in the UI.
2. A database transaction or atomic compound request fires:
   * Updates the debtor record status.
   * Appends a new ledger entry to the transaction table: `type: "INCOME"`, `category: "Repayment"`, `accountId: [E-Wallet ID]`, `amount: [Repayment Amount]`.
   * Invokes a Supabase RPC or localized function to increment the balance of the designated main E-Wallet account.

### 4.3 FD Maturity Push Notification Workflow
1. A `pg_cron` schedule enabled inside Supabase triggers daily at 12:05 AM UTC.
2. The task scans the fixed deposit table for records where the expiry date has been reached and the user has not been notified.
3. It spins up a Supabase Edge Function to hit the Firebase Cloud Messaging (FCM) API, delivering a high-priority push alert to the user's Flutter device before updating the notification status flag.

---

## 5. Architecture Evaluation & Optimization Request

> ### 🎯 Gemini CLI Tasks:
>
> 1. **Technical Feasibility Assessment**: Evaluate potential state sync latencies or performance bottlenecks when working with the `home_widget` plugin alongside real-time data streaming from Supabase. How should data refresh strategies be structured for the home widget?
> 2. **Architecture & Logic Review**: Review the proposed logical workflows. Under conditions of unstable mobile network connectivity, do the **"Social Debt Settlement Workflow"** and **"Multi-Currency Graph Conversion Workflow"** run risks of data inconsistencies? Would switching to native PostgreSQL Triggers be a safer bet for processing automated debt repayments?
> 3. **Optimization Strategy**: For the daily refreshed exchange rate cache, what is the best way to design local state management (e.g., BLoC / Riverpod) and network caching strategies to ensure the app continues to calculate and display total asset values flawlessly in offline or weak network modes?
> 4. **Pitfall Analysis**: What are the common pitfalls when handling decimal values for precise financial arithmetic inside Flutter/Dart? Since Dart doesn't feature a native arbitrary-precision decimal type, what approach or packages do you recommend to eliminate floating-point precision loss?