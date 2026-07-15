require("dotenv").config();
const express = require("express");
const cors = require("cors");
const { AnalysisService } = require("./services/analysis.service");

// Initialize Express app
const app = express();
const port = process.env.PORT || 3000;

// Print full environment details
console.log("\nEnvironment Variables:");
console.log("AZURE_ENDPOINT:", process.env.AZURE_ENDPOINT);
console.log("AZURE_MODEL_NAME:", process.env.AZURE_MODEL_NAME);
console.log("AZURE_API_VERSION:", process.env.AZURE_API_VERSION);
console.log(
  "AZURE_API_KEY length:",
  process.env.AZURE_API_KEY ? process.env.AZURE_API_KEY.length : 0
);
console.log(
  "AZURE_API_KEY first 10 chars:",
  process.env.AZURE_API_KEY
    ? process.env.AZURE_API_KEY.substring(0, 10)
    : "not set"
);

// Middleware
app.use(cors());
app.use(express.json({ limit: "50mb" }));

// Initialize analysis service
const analysisService = new AnalysisService();

// Health check endpoint
app.get("/health", (req, res) => {
  res.json({
    status: "ok",
    timestamp: new Date().toISOString(),
  });
});

// Main analysis endpoint
app.post("/api/analyze-product", async (req, res) => {
  try {
    const { images } = req.body;
    if (!images || !Array.isArray(images)) {
      return res.status(400).json({
        success: false,
        error: "Invalid request format",
        details: "Request must include an array of base64 encoded images",
      });
    }

    const result = await analysisService.analyzeImages(images);

    // Manually construct the final response object
    const finalResponse = {
      success: result.success,
      data: result.data,
      metadata: result.metadata,
      timestamp: new Date().toISOString(),
    };

    // Add a new final check
    console.log(
      `>>> FINAL CHECK: Type of finalResponse.data is: ${typeof finalResponse.data}`
    );
    if (finalResponse.data === null || typeof finalResponse.data !== "object") {
      console.error("!!! ERROR: finalResponse.data is not an object !!!");
      console.error(`!!! Type: ${typeof finalResponse.data}`);
      console.error(`!!! Value: ${JSON.stringify(finalResponse.data)}`);
    }

    return res.status(finalResponse.success ? 200 : 400).json(finalResponse);
  } catch (error) {
    console.error("Error in /api/analyze-product:", error.message);
    res
      .status(500)
      .json({ success: false, error: "An internal server error occurred." });
  }
});

// Error handling middleware
app.use((err, req, res, next) => {
  console.error("Unhandled error:", err);
  res.status(500).json({
    success: false,
    error: "Internal server error",
    details: err.message,
    timestamp: new Date().toISOString(),
  });
});

// Start server
app.listen(port, "0.0.0.0", () => {
  console.log(`\nServer running on port ${port} (http://0.0.0.0:${port})`);
  console.log("Features enabled:");
  console.log("- Multi-image analysis");
  console.log("- Cross-validation between images");
  console.log("- Unified JSON response");
  console.log("- Enhanced error handling");
});
