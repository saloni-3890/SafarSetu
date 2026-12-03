
const fs = require("fs");
const path = require("path");
const grpc = require("@grpc/grpc-js");
const crypto = require("crypto");

const {
    connect,
    hash,
    signers
} = require("@hyperledger/fabric-gateway");

async function withDigitalIDContract(callback) {
    const required = [
        "FABRIC_MSP_ID",
        "FABRIC_CERT_PATH",
        "FABRIC_PRIVATE_KEY_PATH",
        "FABRIC_TLS_CERT_PATH",
        "FABRIC_PEER_ENDPOINT",
        "FABRIC_CHANNEL_NAME",
        "FABRIC_CHAINCODE_NAME"
    ];

    for (const key of required) {
        if (!process.env[key]) {
            throw new Error(`Missing Fabric configuration: ${key}`);
        }
    }

    let client;
    let gateway;

    try {
        const cert = await fs.promises.readFile(
            path.resolve(process.cwd(), process.env.FABRIC_CERT_PATH)
        );

        const privateKeyPem = await fs.promises.readFile(
            path.resolve(process.cwd(), process.env.FABRIC_PRIVATE_KEY_PATH)
        );

        const tlsCert = await fs.promises.readFile(
            path.resolve(process.cwd(), process.env.FABRIC_TLS_CERT_PATH)
        );

        const privateKey = crypto.createPrivateKey(privateKeyPem);
        const signer = signers.newPrivateKeySigner(privateKey);

        client = new grpc.Client(
            process.env.FABRIC_PEER_ENDPOINT,
            grpc.credentials.createSsl(tlsCert),
            {
                "grpc.ssl_target_name_override": "peer0.org1.example.com",
                "grpc.default_authority": "peer0.org1.example.com"
            }
        );

        gateway = connect({
            client,
            identity: {
                mspId: process.env.FABRIC_MSP_ID,
                credentials: cert
            },
            signer,
            hash: hash.sha256
        });

        const network = gateway.getNetwork(
            process.env.FABRIC_CHANNEL_NAME
        );

        const contract = network.getContract(
            process.env.FABRIC_CHAINCODE_NAME
        );

        return await callback(contract);

    } finally {
        if (gateway) gateway.close();
        if (client) client.close();
    }
}

async function getDigitalIDFromBlockchain(idNumber) {
    return withDigitalIDContract(async (contract) => {
        const result = await contract.evaluateTransaction(
            "GetDigitalID",
            idNumber
        );

        return JSON.parse(Buffer.from(result).toString("utf8"));
    });
}

module.exports = {
    withDigitalIDContract,
    getDigitalIDFromBlockchain
};
