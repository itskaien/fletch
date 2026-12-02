# Fletch V1

1. Monorepo Setup:

- Initialize root npm workspace.
- Create folder structure: `apps/web` (Next.js), `apps/api` (Node.js), `packages/contracts` (Foundry), `packages/sdk` (TypeScript).
- Configure root `package.json` with workspaces array.

2. SDK: Core Math:

- Create function `getEffectiveBalance(rawBalance, uiMultiplier)`.
- Formula: `(rawBalance * uiMultiplier) / 1e18`.
- Edge case: If `uiMultiplier` is 0, return `rawBalance`.
- Export standard ABIs for ERC-20 and ERC-8056.

3. Smart Contracts: Setup:

- Run `forge init` inside `packages/contracts`.
- Add Robinhood Testnet RPC URL (Alchemy) to `foundry.toml`.

4. Smart Contracts: Router State:

- Create `FletchRouter.sol`.
- Define struct `Invoice { address merchant; uint256 amountUSD; bool isPaid; bool autoConvert; }`.
- Mapping to store invoices by ID.
- Set `FeeBps` (e.g., 50 for 0.5%) and FeeCollector address.

5. Smart Contracts: Create Invoice:

- Function `createInvoice(amountUSD, autoConvert)`.
- Generate unique ID.
- Store struct in mapping.
- Emit `InvoiceCreated` event.

6. Smart Contracts: Pay Invoice (Mocked Swap):

- Function `payInvoice(invoiceId, tokenAddress, amount)`.
- Verify invoice exists and is not paid.
- Transfer `tokenAddress` from payer to `FletchRouter`.
- Mock Swap Logic: Since testnet DEX lacks liquidity, do not call a DEX.
- If `autoConvert` is true: Emit an event `MockSwapExecuted` (simulating conversion) and transfer the token directly to the merchant.
- If `autoConvert` is false: Transfer the token directly to the merchant.
- Deduct fee and transfer to FeeCollector.
- Mark invoice as paid. Emit `InvoicePaid`.

7. Smart Contracts: Testing & Deployment:

- Write Foundry tests for invoice creation, payment, and multiplier math.
  (test on anvil locally fisrt)
- Deploy `FletchRouter` to Robinhood Testnet using `forge create`.

8. Backend: API Setup:

- Initialize Express app in `apps/api`.
- Setup Prisma with Postgres.
- Create schemas: `Merchant`, `Invoice`, `Webhook`.

9. Backend: Indexer:

- Write a script using `viem` to listen for `InvoicePaid` events from the deployed `FletchRouter`.
- Update invoice status to "Paid" in Postgres when event is caught.

10. Backend: Invoice API:

- `POST /api/invoices`: Create a record in DB and trigger `createInvoice` on-chain.
- `GET /api/invoices/:id`: Return invoice details (amount, merchant, status) for checkout page.

11. Backend: Webhooks:

- When Indexer marks invoice as paid, send POST request to merchant's webhook URL.
- Payload includes `invoiceId`, `txHash`, `tokenUsed`.

12. Frontend: Web3 Setup:

- Initialize Next.js app in `apps/web`.
- Install `wagmi`, `viem`, `@tanstack/react-query`.
- Wrap app in providers and add Connect Wallet button.

13. Frontend: Checkout UI:

- Route `/pay/[invoiceId]`.
- Fetch invoice details from API.
- Use `viem` to read connected wallet's token balances.
- Apply SDK `getEffectiveBalance` math to display true spendable balance.
- Show list of valid tokens (filtering out tokens with $0 value).

14. Frontend: Checkout Execution:

- User selects token.
- Call `payInvoice` on `FletchRouter` using `wagmi`.
- Wait for transaction confirmation.
- Display success screen.

15. Frontend: Merchant Dashboard:

- Route `/dashboard`.
- Auth via wallet connection.
- Fetch invoices from API.
- Show total volume and payment status.

16. Frontend: Create Invoice:

- Form to enter USD amount and toggle auto-convert.
- Submit calls `POST /api/invoices`.
- Generate shareable link and QR code.

17. End-to-End Test:

- Deploy on testnet.
- Create invoice on Dashboard.
- Use a second wallet to pay.
- Confirm merchant receives token and webhook fires.

18. Production Deployment:

- Deploy Frontend to Vercel.
- Deploy API and Indexer to Render.
- Deploy Contracts to Mainnet (when ready).
