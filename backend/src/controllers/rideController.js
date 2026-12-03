
const Ride = require("../models/Ride");

const startRide = async (req, res) => {
    try {
        const {
            destination,
            driverName,
            vehicleNumber,
            expectedArrival,
        } = req.body;

        if (
            !destination?.trim() ||
            !driverName?.trim() ||
            !vehicleNumber?.trim()
        ) {
            return res.status(400).json({
                success: false,
                message: "Destination, driver and vehicle number are required.",
            });
        }

        const existingRide = await Ride.findOne({
            where: {
                userId: req.user.id,
                status: "ACTIVE",
            },
        });

        if (existingRide) {
            return res.status(409).json({
                success: false,
                message: "You already have an active ride.",
                ride: existingRide,
            });
        }

        const ride = await Ride.create({
            userId: req.user.id,
            destination: destination.trim(),
            driverName: driverName.trim(),
            vehicleNumber: vehicleNumber.trim().toUpperCase(),
            expectedArrival: expectedArrival || null,
        });

        return res.status(201).json({
            success: true,
            message: "Ride started successfully.",
            ride,
        });
    } catch (error) {
        console.error("Start ride error:", error);

        return res.status(500).json({
            success: false,
            message: "Unable to start ride.",
        });
    }
};

const getActiveRide = async (req, res) => {
    try {
        const ride = await Ride.findOne({
            where: {
                userId: req.user.id,
                status: "ACTIVE",
            },
            order: [["createdAt", "DESC"]],
        });

        return res.json({
            success: true,
            ride,
        });
    } catch (error) {
        console.error("Get active ride error:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to fetch active ride.",
        });
    }
};

const updateRideLocation = async (req, res) => {
    try {
        const { latitude, longitude } = req.body;

        if (
            typeof latitude !== "number" ||
            typeof longitude !== "number" ||
            !Number.isFinite(latitude) ||
            !Number.isFinite(longitude) ||
            latitude < -90 ||
            latitude > 90 ||
            longitude < -180 ||
            longitude > 180
        ) {
            return res.status(400).json({
                success: false,
                message: "Valid latitude and longitude are required.",
            });
        }

        const ride = await Ride.findOne({
            where: {
                id: req.params.id,
                userId: req.user.id,
                status: "ACTIVE",
            },
        });

        if (!ride) {
            return res.status(404).json({
                success: false,
                message: "Active ride not found.",
            });
        }

        await ride.update({
            latitude,
            longitude,
            lastLocationAt: new Date(),
        });

        return res.json({
            success: true,
            message: "Ride location updated.",
            ride,
        });
    } catch (error) {
        console.error("Update ride location error:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to update ride location.",
        });
    }
};

const endRide = async (req, res) => {
    try {
        const { status } = req.body;

        if (!["COMPLETED", "CANCELLED"].includes(status)) {
            return res.status(400).json({
                success: false,
                message: "Status must be COMPLETED or CANCELLED.",
            });
        }

        const ride = await Ride.findOne({
            where: {
                id: req.params.id,
                userId: req.user.id,
                status: "ACTIVE",
            },
        });

        if (!ride) {
            return res.status(404).json({
                success: false,
                message: "Active ride not found.",
            });
        }

        await ride.update({
            status,
            endTime: new Date(),
        });

        return res.json({
            success: true,
            message: status === "COMPLETED"
                ? "Ride completed successfully."
                : "Ride cancelled.",
            ride,
        });
    } catch (error) {
        console.error("End ride error:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to end ride.",
        });
    }
};

const getRideHistory = async (req, res) => {
    try {
        const rides = await Ride.findAll({
            where: { userId: req.user.id },
            order: [["createdAt", "DESC"]],
            limit: 50,
        });

        return res.json({
            success: true,
            rides,
        });
    } catch (error) {
        console.error("Ride history error:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to fetch ride history.",
        });
    }
};

module.exports = {
    startRide,
    getActiveRide,
    updateRideLocation,
    endRide,
    getRideHistory,
};
