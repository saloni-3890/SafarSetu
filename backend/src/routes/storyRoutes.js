const express = require("express");

const {
    createStory,
    getStories,
    getMyStories,
    deleteStory,
    getPendingStories,
    moderateStory,
} = require("../controllers/storyController");

const {
    authenticateToken,
    requireAdmin,
} = require("../middleware/authMiddleware");

const router = express.Router();

// Submit a new story
router.post("/", authenticateToken, createStory);

// Get approved public stories
router.get("/", authenticateToken, getStories);

// Get logged-in user's stories
router.get("/my", authenticateToken, getMyStories);

// Delete user's own story
router.delete("/:id", authenticateToken, deleteStory);
// Get pending stories - Admin only
router.get(
    "/admin/pending",
    authenticateToken,
    requireAdmin,
    getPendingStories
);

// Approve or reject a story - Admin only
router.patch(
    "/admin/:id",
    authenticateToken,
    requireAdmin,
    moderateStory
);
module.exports = router;