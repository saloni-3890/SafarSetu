
const SosAlert = require("../models/SosAlert");
const SafeJourney = require("../models/SafeJourney");

const getSafetyTimeline = async (req, res) => {
    try {
        const userId = req.user.id;

        const [sosAlerts, journeys] = await Promise.all([
            SosAlert.findAll({
                where: { userId },
                attributes: [
                    "id",
                    "latitude",
                    "longitude",
                    "status",
                    "createdAt",
                    "updatedAt",
                ],
            }),

            SafeJourney.findAll({
                where: { userId },
                attributes: [
                    "id",
                    "destination",
                    "startTime",
                    "expectedArrival",
                    "lastCheckIn",
                    "status",
                    "createdAt",
                    "updatedAt",
                ],
            }),
        ]);

        const events = [];

        // SOS activities
        for (const alert of sosAlerts) {
            events.push({
                id: `sos-${alert.id}-activated`,
                type: "sos",
                title: "SOS Activated",
                description: "Emergency SOS alert was activated.",
                time: alert.createdAt,
                status: alert.status,
                latitude: alert.latitude,
                longitude: alert.longitude,
            });

            if (
                alert.status.toLowerCase() === "resolved" &&
                new Date(alert.updatedAt) > new Date(alert.createdAt)
            ) {
                events.push({
                    id: `sos-${alert.id}-resolved`,
                    type: "sos",
                    title: "SOS Resolved",
                    description: "Your SOS alert was resolved.",
                    time: alert.updatedAt,
                    status: "resolved",
                });
            }
        }

        // Safe Journey activities
        for (const journey of journeys) {
            events.push({
                id: `journey-${journey.id}-started`,
                type: "journey",
                title: "Safe Journey Started",
                description: `Your journey to ${journey.destination} started.`,
                time: journey.startTime,
                status: journey.status,
            });

            // Show latest check-in only.
            // The initial lastCheckIn is set to startTime, so skip it.
            if (
                journey.lastCheckIn &&
                new Date(journey.lastCheckIn).getTime() >
                    new Date(journey.startTime).getTime()
            ) {
                events.push({
                    id: `journey-${journey.id}-checkin`,
                    type: "check_in",
                    title: "Safety Check-in",
                    description: `You checked in during your journey to ${journey.destination}.`,
                    time: journey.lastCheckIn,
                    status: journey.status,
                });
            }

            if (
                ["COMPLETED", "CANCELLED", "MISSED"].includes(journey.status)
            ) {
                events.push({
                    id: `journey-${journey.id}-${journey.status.toLowerCase()}`,
                    type: "journey",
                    title: `Journey ${journey.status.charAt(0) + journey.status.slice(1).toLowerCase()}`,
                    description: `Your journey to ${journey.destination} was ${journey.status.toLowerCase()}.`,
                    time: journey.updatedAt,
                    status: journey.status,
                });
            }
        }

        // Latest activities first
        events.sort(
            (a, b) => new Date(b.time).getTime() - new Date(a.time).getTime()
        );

        return res.status(200).json({
            success: true,
            events,
        });

    } catch (error) {
        console.error("Get safety timeline error:", error);

        return res.status(500).json({
            success: false,
            message: "Unable to fetch safety timeline.",
        });
    }
};

module.exports = {
    getSafetyTimeline,
};
