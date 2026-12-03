const express = require("express");
const router = express.Router();
const authority = require("../controllers/authorityController");

router.get("/verify/:idNumber", authority.publicVerifyDigitalID);

module.exports = router;