
const express = require("express");
const router = express.Router();

const { authenticateToken } = require("../middleware/authMiddleware");

const {
    upload,
    uploadEvidence,
    getEvidences,
    downloadEvidence,
    deleteEvidence,
} = require("../controllers/evidenceController");

router.post(
    "/upload",
    authenticateToken,
    (req, res, next) => {
        upload.single("file")(req, res, (error) => {
            if (error) {
                return res.status(400).json({
                    success: false,
                    message: error.message,
                });
            }
            next();
        });
    },
    uploadEvidence
);

router.get("/", authenticateToken, getEvidences);
router.get("/:id/download", authenticateToken, downloadEvidence);
router.delete("/:id", authenticateToken, deleteEvidence);

module.exports = router;
