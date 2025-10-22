# Merchant Account Services

Smart contract system that enables businesses to accept payments, manage merchant accounts, and handle disputes through blockchain infrastructure. Merchants create accounts, process customer payments with automatic fee deduction, and resolve chargebacks when necessary.

**Payment Flow**

Merchants register accounts which start with zero balance and active status. When processing payments, the contract automatically deducts a 3% processing fee and credits the net amount to the merchant's balance. All transactions are recorded with complete details for auditing and reconciliation.

**Chargeback Management**  

The platform admin can file chargebacks on behalf of customers, linking them to specific transactions. Chargebacks enter pending status and can be approved or denied. Approved chargebacks deduct funds from merchant balances, while the system tracks total chargeback counts per merchant for risk assessment.

Merchants withdraw available balance whenever needed. The contract maintains comprehensive statistics including total payment volume processed and chargeback history, giving both merchants and platform operators full visibility into account activity.
