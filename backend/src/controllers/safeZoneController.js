
const { getNearbySafeZones } = require("../services/safeZoneService");

const getSafeZones = async (req, res) => {
    try {
        const latitude = Number(req.query.latitude);
        const longitude = Number(req.query.longitude);
        const radius = req.query.radius === undefined
            ? 3000
            : Number(req.query.radius);

        // Validate coordinates.
        if (
            !Number.isFinite(latitude) ||
            !Number.isFinite(longitude) ||
            latitude < -90 ||
            latitude > 90 ||
            longitude < -180 ||
            longitude > 180
        ) {
            return res.status(400).json({
                success: false,
                message: "Please provide valid latitude and longitude.",
            });
        }

        // Limit radius to prevent unnecessarily large requests.
        if (
            !Number.isInteger(radius) ||
            radius < 100 ||
            radius > 10000
        ) {
            return res.status(400).json({
                success: false,
                message: "Radius must be between 100 and 10000 meters.",
            });
        }

        const safeZones = await getNearbySafeZones(
            latitude,
            longitude,
            radius
        );

        return res.status(200).json({
            success: true,
            message: "Nearby emergency facilities fetched successfully.",
            count: safeZones.length,
            searchArea: {
                latitude,
                longitude,
                radius,
            },
            safeZones,
        });
    } catch (error) {
        console.error("Safe Zone Controller Error:", error.message);

        return res.status(502).json({
            success: false,
            message: "Unable to fetch nearby facilities. Please try again.",
        });
    }
};

module.exports = {
    getSafeZones,
};
