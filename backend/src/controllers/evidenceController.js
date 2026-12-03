
const fs = require("fs");
const path = require("path");
const multer = require("multer");
const crypto = require("crypto");
const Evidence = require("../models/Evidence");

const uploadDir = path.join(__dirname, "../../uploads/evidence");

fs.mkdirSync(uploadDir, { recursive: true });

// Supported file extensions
const allowedExtensions = {
    // Photos
    ".jpg": "PHOTO",
    ".jpeg": "PHOTO",
    ".png": "PHOTO",
    ".webp": "PHOTO",
    ".heic": "PHOTO",
    ".heif": "PHOTO",

    // Videos
    ".mp4": "VIDEO",
    ".mov": "VIDEO",
    ".webm": "VIDEO",

    // Audio
    ".mp3": "AUDIO",
    ".wav": "AUDIO",
    ".m4a": "AUDIO",
    ".aac": "AUDIO",
    ".ogg": "AUDIO",

    // Documents
    ".pdf": "DOCUMENT",
    ".doc": "DOCUMENT",
    ".docx": "DOCUMENT",
    ".txt": "DOCUMENT",
};

// File storage
const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        cb(null, uploadDir);
    },

    filename: (req, file, cb) => {
        const extension = path.extname(file.originalname).toLowerCase();
        cb(null, `${crypto.randomUUID()}${extension}`);
    },
});

// Multer upload configuration
const upload = multer({
    storage,
    limits: {
        fileSize: 100 * 1024 * 1024,
    },

    fileFilter: (req, file, cb) => {
        const extension = path.extname(file.originalname).toLowerCase();

        if (!allowedExtensions[extension]) {
            return cb(new Error("File type not supported"));
        }

        file.evidenceType = allowedExtensions[extension];
        cb(null, true);
    },
});

// Upload Evidence
const uploadEvidence = async (req, res) => {
    try {
        if (!req.file) {
            return res.status(400).json({
                success: false,
                message: "Please select a supported file",
            });
        }

        const evidence = await Evidence.create({
            userId: req.user.id,
            originalName: req.file.originalname,
            fileName: req.file.filename,
            fileType: req.file.evidenceType,
            mimeType: req.file.mimetype || "application/octet-stream",
            fileSize: req.file.size,
        });

        return res.status(201).json({
            success: true,
            message: "Evidence uploaded successfully",
            evidence,
        });
    } catch (error) {
        if (req.file) {
            fs.promises.unlink(req.file.path).catch(() => {});
        }

        console.error("Evidence upload error:", error);

        return res.status(500).json({
            success: false,
            message: "Could not save evidence",
        });
    }
};

// Get logged-in user's Evidence
const getEvidences = async (req, res) => {
    try {
        const evidences = await Evidence.findAll({
            where: {
                userId: req.user.id,
            },
            attributes: [
                "id",
                "originalName",
                "fileType",
                "mimeType",
                "fileSize",
                "createdAt",
            ],
            order: [["createdAt", "DESC"]],
        });

        return res.json({
            success: true,
            evidences,
        });
    } catch (error) {
        console.error("Get evidence error:", error);

        return res.status(500).json({
            success: false,
            message: "Could not fetch evidence",
        });
    }
};

// Download Evidence
const downloadEvidence = async (req, res) => {
    try {
        const evidence = await Evidence.findOne({
            where: {
                id: req.params.id,
                userId: req.user.id,
            },
        });

        if (!evidence) {
            return res.status(404).json({
                success: false,
                message: "Evidence not found",
            });
        }

        const filePath = path.join(uploadDir, evidence.fileName);

        if (!fs.existsSync(filePath)) {
            return res.status(404).json({
                success: false,
                message: "File is missing from storage",
            });
        }

        return res.download(filePath, evidence.originalName);
    } catch (error) {
        console.error("Download evidence error:", error);

        return res.status(500).json({
            success: false,
            message: "Could not download evidence",
        });
    }
};

// Delete Evidence
const deleteEvidence = async (req, res) => {
    try {
        const evidence = await Evidence.findOne({
            where: {
                id: req.params.id,
                userId: req.user.id,
            },
        });

        if (!evidence) {
            return res.status(404).json({
                success: false,
                message: "Evidence not found",
            });
        }

        const filePath = path.join(uploadDir, evidence.fileName);

        await evidence.destroy();

        await fs.promises.unlink(filePath).catch(() => {});

        return res.json({
            success: true,
            message: "Evidence deleted successfully",
        });
    } catch (error) {
        console.error("Delete evidence error:", error);

        return res.status(500).json({
            success: false,
            message: "Could not delete evidence",
        });
    }
};

module.exports = {
    upload,
    uploadEvidence,
    getEvidences,
    downloadEvidence,
    deleteEvidence,
};
