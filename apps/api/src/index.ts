import express from "express";
import cors from "cors";
import { prisma } from "./db.js";
import { startIndexer } from "./indexer.js";

const app = express();
app.use(cors());
app.use(express.json());

app.post("/api/invoices", async (req, res) => {
  try {
    const { invoiceId, amountUSD, autoConvert, merchantAddress } = req.body;

    if (!invoiceId || !amountUSD || !merchantAddress) {
      return res.status(400).json({ error: "Missing required fields" });
    }

    let merchant = await prisma.merchant.findUnique({
      where: { address: merchantAddress },
    });

    if (!merchant) {
      merchant = await prisma.merchant.create({
        data: { address: merchantAddress },
      });
    }

    const invoice = await prisma.invoice.create({
      data: {
        invoiceId: invoiceId.toString(),
        merchantId: merchant.id,
        amountUSD: amountUSD.toString(),
        autoConvert: autoConvert || false,
      },
    });

    res.status(201).json(invoice);
  } catch (error) {
    console.error("Failed to create invoice:", error);
    res.status(500).json({ error: "Internal server error" });
  }
});

app.get("/api/invoices/:id", async (req, res) => {
  try {
    const invoice = await prisma.invoice.findUnique({
      where: { invoiceId: req.params.id },
      include: { merchant: true },
    });

    if (!invoice) {
      return res.status(404).json({ error: "Invoice not found" });
    }

    res.json(invoice);
  } catch (error) {
    console.error("Failed to fetch invoice:", error);
    res.status(500).json({ error: "Internal server error" });
  }
});

app.get("/health", (req, res) => {
  res.json({ status: "ok" });
});

const PORT = process.env.PORT || 3001;

app.listen(PORT, () => {
  console.log(`API running on port ${PORT}`);
  startIndexer();
});
