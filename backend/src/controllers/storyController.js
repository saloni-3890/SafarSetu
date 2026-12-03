const Story = require("../models/Story");


// CREATE STORY
const createStory = async (req, res) => {
    try {
        const {
            title,
            content,
            category,
            isAnonymous,
        } = req.body;

       // Validate title and content types
if (typeof title !== "string" || typeof content !== "string") {
    return res.status(400).json({
        success: false,
        message: "Title and content must be valid text",
    });
}

// Remove unnecessary spaces
const trimmedTitle = title.trim();
const trimmedContent = content.trim();

// Validate title
if (!trimmedTitle) {
    return res.status(400).json({
        success: false,
        message: "Story title is required",
    });
}

// Maximum title length: 150 characters
if (trimmedTitle.length > 150) {
    return res.status(400).json({
        success: false,
        message: "Title cannot exceed 150 characters",
    });
}

// Validate story content
if (!trimmedContent) {
    return res.status(400).json({
        success: false,
        message: "Story content is required",
    });
}

// Maximum content length: 10000 characters
if (trimmedContent.length > 10000) {
    return res.status(400).json({
        success: false,
        message: "Story content cannot exceed 10000 characters",
    });
}

// Allowed story categories
const allowedCategories = [
    "SAFETY",
    "HARASSMENT",
    "TRAVEL",
    "COLLEGE",
    "WORKPLACE",
    "ONLINE_SAFETY",
    "OTHER",
];

// Validate category
if (
    category !== undefined &&
    category !== null &&
    (
        typeof category !== "string" ||
        !allowedCategories.includes(category)
    )
) {
    return res.status(400).json({
        success: false,
        message: "Invalid story category",
    });
}

// Validate anonymous flag
if (
    isAnonymous !== undefined &&
    typeof isAnonymous !== "boolean"
) {
    return res.status(400).json({
        success: false,
        message: "isAnonymous must be true or false",
    });
}

        const story = await Story.create({
            userId: req.user.id,
           title: trimmedTitle,
content: trimmedContent,
            category: category || "OTHER",
            isAnonymous: isAnonymous !== false,
            status: "APPROVED",
        });

        return res.status(201).json({
            success: true,
            message: "Story submitted for review",
            story,
        });

    } catch (error) {
        console.error("Create story error:", error);

        return res.status(500).json({
            success: false,
            message: "Server error",
        });
    }
};


// GET APPROVED STORIES
const getStories = async (req, res) => {
    try {
       const stories = await Story.findAll({
    attributes: [
        "id",
        "title",
        "content",
        "category",
        "isAnonymous",
        "status",
        "createdAt",
    ],
    where: {
        status: "APPROVED",
    },
    order: [["createdAt", "DESC"]],
});

        return res.status(200).json({
            success: true,
            stories,
        });

    } catch (error) {
        console.error("Get stories error:", error);

        return res.status(500).json({
            success: false,
            message: "Server error",
        });
    }
};
// GET PENDING STORIES - ADMIN ONLY
const getPendingStories = async (req, res) => {
    try {
        const stories = await Story.findAll({
            where: {
                status: "PENDING",
            },
            attributes: [
                "id",
                "userId",
                "title",
                "content",
                "category",
                "isAnonymous",
                "status",
                "createdAt",
            ],
            order: [["createdAt", "ASC"]],
        });

        return res.status(200).json({
            success: true,
            stories,
        });
    } catch (error) {
        console.error("Get pending stories error:", error);

        return res.status(500).json({
            success: false,
            message: "Server error",
        });
    }
};
// MODERATE STORY - ADMIN ONLY
const moderateStory = async (req, res) => {
    try {
        const { id } = req.params;
        const { status } = req.body;

        if (!/^\d+$/.test(id) || Number(id) <= 0) {
            return res.status(400).json({
                success: false,
                message: "Invalid story ID",
            });
        }

        if (!["APPROVED", "REJECTED"].includes(status)) {
            return res.status(400).json({
                success: false,
                message: "Status must be APPROVED or REJECTED",
            });
        }

        const story = await Story.findByPk(Number(id));

        if (!story) {
            return res.status(404).json({
                success: false,
                message: "Story not found",
            });
        }

        if (story.status !== "PENDING") {
            return res.status(409).json({
                success: false,
                message: "Only pending stories can be moderated",
            });
        }

        story.status = status;
        await story.save();

        return res.status(200).json({
            success: true,
            message: `Story ${status.toLowerCase()} successfully`,
            story: {
                id: story.id,
                status: story.status,
            },
        });
    } catch (error) {
        console.error("Moderate story error:", error);

        return res.status(500).json({
            success: false,
            message: "Server error",
        });
    }
};


// GET MY STORIES
const getMyStories = async (req, res) => {
    try {
        const stories = await Story.findAll({
            where: {
                userId: req.user.id,
            },
            order: [["createdAt", "DESC"]],
        });

        return res.status(200).json({
            success: true,
            stories,
        });

    } catch (error) {
        console.error("Get my stories error:", error);

        return res.status(500).json({
            success: false,
            message: "Server error",
        });
    }
};


// DELETE MY STORY
const deleteStory = async (req, res) => {
    try {
        const { id } = req.params;

        const story = await Story.findOne({
            where: {
                id,
                userId: req.user.id,
            },
        });

        if (!story) {
            return res.status(404).json({
                success: false,
                message: "Story not found",
            });
        }

        await story.destroy();

        return res.status(200).json({
            success: true,
            message: "Story deleted successfully",
        });

    } catch (error) {
        console.error("Delete story error:", error);

        return res.status(500).json({
            success: false,
            message: "Server error",
        });
    }
};


module.exports = {
    createStory,
    getStories,
    getMyStories,
    deleteStory,
    getPendingStories,
    moderateStory,
};