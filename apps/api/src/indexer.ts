import { createPublicClient, http, parseAbiItem } from "viem";
import { prisma } from "./db.js";
import "dotenv/config";

const FLETCH_ROUTER_ADDRESS = "0xC0dAdd75c4f45f37F6Fc19932e9fA1791d919547";

const client = createPublicClient({
  transport: http("https://rpc.testnet.chain.robinhood.com"),
});

const invoicePaidEvent = parseAbiItem(
  "event InvoicePaid(uint256 indexed invoiceId, address indexed payer, address token, uint256 amount, bool swapped)",
);

export function startIndexer() {
  console.log("Listening for InvoicePaid events...");

  client.watchContractEvent({
    address: FLETCH_ROUTER_ADDRESS,
    abi: [invoicePaidEvent],
    eventName: "InvoicePaid",
    onLogs: async (logs) => {
      for (const log of logs) {
        const { invoiceId, payer, token } = log.args;

        if (invoiceId === undefined) continue;

        try {
          console.log(
            `Payment detected for Invoice #${invoiceId} from ${payer}`,
          );

          const updatedInvoice = await prisma.invoice.update({
            where: { invoiceId: invoiceId.toString() },
            data: {
              isPaid: true,
              txHash: log.transactionHash,
            },
            include: { merchant: true },
          });

          console.log(`Database updated for Invoice #${invoiceId}`);

          // Webhook Logic
          if (updatedInvoice.merchant.webhook) {
            console.log(
              `Sending webhook to ${updatedInvoice.merchant.webhook}`,
            );

            fetch(updatedInvoice.merchant.webhook, {
              method: "POST",
              headers: { "Content-Type": "application/json" },
              body: JSON.stringify({
                event: "invoice.paid",
                invoiceId: invoiceId.toString(),
                txHash: log.transactionHash,
                tokenUsed: token,
                amountUSD: updatedInvoice.amountUSD,
              }),
            }).catch((err) => console.error("Webhook failed:", err));
          }
        } catch (error) {
          console.error("Failed to update database:", error);
        }
      }
    },
  });
}
