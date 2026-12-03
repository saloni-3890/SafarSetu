
const express = require("express");
const router = express.Router();

const { authenticateToken } = require("../middleware/authMiddleware");
const authority = require("../controllers/authorityController");

router.use(authenticateToken);

router.use((req, res, next) => {
    if (req.user.role !== "USER") {
        return res.status(403).json({
            success: false,
            message: "Tourist access only"
        });
    }
    next();
});

router.post("/location", authority.submitTouristLocation);
router.post("/digital-id", authority.createDigitalID);

module.exports = router;
