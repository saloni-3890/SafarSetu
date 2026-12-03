
const OVERPASS_SERVERS = [
    "https://ovp.dresel.systems/api-as/interpreter",
    "https://overpass.private.coffee/api/interpreter",
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
];

const ALLOWED_CATEGORIES = {
    police: "Police Station",
    hospital: "Hospital",
    fire_station: "Fire Station",
};

const calculateDistance = (lat1, lon1, lat2, lon2) => {
    const earthRadius = 6371000;

    const toRadians = (degrees) => degrees * (Math.PI / 180);

    const dLat = toRadians(lat2 - lat1);
    const dLon = toRadians(lon2 - lon1);

    const a =
        Math.sin(dLat / 2) ** 2 +
        Math.cos(toRadians(lat1)) *
        Math.cos(toRadians(lat2)) *
        Math.sin(dLon / 2) ** 2;

    return Math.round(
        earthRadius * 2 *
        Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))
    );
};

const fetchFromOverpass = async (query) => {
    let lastError;

    for (const server of OVERPASS_SERVERS) {
        try {
            console.log("Trying OpenStreetMap server:", server);

            const response = await fetch(server, {
                method: "POST",
                headers: {
                    "Content-Type": "application/x-www-form-urlencoded",
                    "User-Agent": "SafarSetu/1.0",
                },
                body: new URLSearchParams({ data: query }),
                signal: AbortSignal.timeout(25000),
            });

            if (!response.ok) {
                throw new Error(`Overpass HTTP ${response.status}`);
            }

            const data = await response.json();

            console.log("OpenStreetMap data received successfully.");

            return data;
        } catch (error) {
            lastError = error;

            console.error(
                "Overpass server failed:",
                server,
                error.message
            );
        }
    }

    throw new Error(
        `All OpenStreetMap servers failed. ${lastError?.message || ""}`
    );
};

const getNearbySafeZones = async (
    latitude,
    longitude,
    radius = 3000
) => {
    const query = `
        [out:json][timeout:25];
        (
            node(around:${radius},${latitude},${longitude})["amenity"~"^(police|hospital|fire_station)$"];
            way(around:${radius},${latitude},${longitude})["amenity"~"^(police|hospital|fire_station)$"];
            relation(around:${radius},${latitude},${longitude})["amenity"~"^(police|hospital|fire_station)$"];
        );
        out center tags;
    `;

    const data = await fetchFromOverpass(query);

    return (data.elements || [])
        .map((element) => {
            const tags = element.tags || {};
            const category = tags.amenity;

            if (!ALLOWED_CATEGORIES[category]) {
                return null;
            }

            const lat = element.lat ?? element.center?.lat;
            const lon = element.lon ?? element.center?.lon;

            if (
                typeof lat !== "number" ||
                typeof lon !== "number"
            ) {
                return null;
            }

            const addressParts = [
                tags["addr:housenumber"],
                tags["addr:street"],
                tags["addr:suburb"],
                tags["addr:city"],
                tags["addr:postcode"],
            ].filter(Boolean);

            return {
                id: `${element.type}_${element.id}`,
                osmId: element.id,
                osmType: element.type,
                name: tags.name || ALLOWED_CATEGORIES[category],
                category,
                categoryLabel: ALLOWED_CATEGORIES[category],
                latitude: lat,
                longitude: lon,
                address: addressParts.join(", ") || null,
                phone: tags.phone || tags["contact:phone"] || null,
                distanceMeters: calculateDistance(
                    latitude,
                    longitude,
                    lat,
                    lon
                ),
                source: "OpenStreetMap",
                verified: false,
            };
        })
        .filter(Boolean)
        .sort((a, b) => a.distanceMeters - b.distanceMeters);
};

module.exports = {
    getNearbySafeZones,
};
