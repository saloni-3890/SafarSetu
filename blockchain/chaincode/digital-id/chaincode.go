
package main

import (
	"encoding/hex"
	"encoding/json"
	"fmt"
	"strings"
	"time"

	"github.com/hyperledger/fabric-contract-api-go/contractapi"
)

type DigitalIDContract struct {
	contractapi.Contract
}

type DigitalID struct {
	ID         string `json:"id"`
	Hash       string `json:"hash"`
	Status     string `json:"status"`
	Issuer     string `json:"issuer"`
	CreatedAt  string `json:"createdAt"`
	VerifiedAt string `json:"verifiedAt"`
}

func transactionTime(ctx contractapi.TransactionContextInterface) (string, error) {
	ts, err := ctx.GetStub().GetTxTimestamp()
	if err != nil {
		return "", err
	}
	return time.Unix(ts.Seconds, int64(ts.Nanos)).UTC().Format(time.RFC3339), nil
}

func validateHash(value string) error {
	value = strings.TrimSpace(value)
	if len(value) != 64 {
		return fmt.Errorf("hash must be a 64-character SHA-256 value")
	}
	if _, err := hex.DecodeString(value); err != nil {
		return fmt.Errorf("invalid SHA-256 hash")
	}
	return nil
}

func (c *DigitalIDContract) CreateDigitalID(
	ctx contractapi.TransactionContextInterface,
	id string,
	hash string,
) error {
	id = strings.TrimSpace(id)
	if id == "" {
		return fmt.Errorf("digital ID reference is required")
	}
	if err := validateHash(hash); err != nil {
		return err
	}

	existing, err := ctx.GetStub().GetState(id)
	if err != nil {
		return err
	}
	if existing != nil {
		return fmt.Errorf("digital ID %s already exists", id)
	}

	now, err := transactionTime(ctx)
	if err != nil {
		return err
	}

	record := DigitalID{
		ID:        id,
		Hash:      strings.ToLower(hash),
		Status:    "PENDING",
		Issuer:    "",
		CreatedAt: now,
	}

	data, err := json.Marshal(record)
	if err != nil {
		return err
	}

	return ctx.GetStub().PutState(id, data)
}

func (c *DigitalIDContract) GetDigitalID(
	ctx contractapi.TransactionContextInterface,
	id string,
) (*DigitalID, error) {
	data, err := ctx.GetStub().GetState(id)
	if err != nil {
		return nil, err
	}
	if data == nil {
		return nil, fmt.Errorf("digital ID %s not found", id)
	}

	var record DigitalID
	if err := json.Unmarshal(data, &record); err != nil {
		return nil, err
	}
	return &record, nil
}

func (c *DigitalIDContract) VerifyDigitalID(
	ctx contractapi.TransactionContextInterface,
	id string,
	status string,
	issuer string,
) error {
	status = strings.ToUpper(strings.TrimSpace(status))
	issuer = strings.TrimSpace(issuer)

	if status != "VERIFIED" && status != "REJECTED" {
		return fmt.Errorf("status must be VERIFIED or REJECTED")
	}
	if issuer == "" {
		return fmt.Errorf("issuer is required")
	}

	record, err := c.GetDigitalID(ctx, id)
	if err != nil {
		return err
	}
	if record.Status == "REVOKED" {
		return fmt.Errorf("revoked digital ID cannot be verified")
	}

	now, err := transactionTime(ctx)
	if err != nil {
		return err
	}

	record.Status = status
	record.Issuer = issuer
	record.VerifiedAt = now

	data, err := json.Marshal(record)
	if err != nil {
		return err
	}
	return ctx.GetStub().PutState(id, data)
}

func (c *DigitalIDContract) RevokeDigitalID(
	ctx contractapi.TransactionContextInterface,
	id string,
	issuer string,
) error {
	issuer = strings.TrimSpace(issuer)
	if issuer == "" {
		return fmt.Errorf("issuer is required")
	}

	record, err := c.GetDigitalID(ctx, id)
	if err != nil {
		return err
	}

	now, err := transactionTime(ctx)
	if err != nil {
		return err
	}

	record.Status = "REVOKED"
	record.Issuer = issuer
	record.VerifiedAt = now

	data, err := json.Marshal(record)
	if err != nil {
		return err
	}
	return ctx.GetStub().PutState(id, data)
}

func main() {
	chaincode, err := contractapi.NewChaincode(&DigitalIDContract{})
	if err != nil {
		panic(err)
	}
	if err := chaincode.Start(); err != nil {
		panic(err)
	}
}
