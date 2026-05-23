.PHONY: phase-one apply-phase-one phase-two verify clean help

help:
	@echo "Bootstrap the Terraform state backend. Two phases."
	@echo
	@echo "  make phase-one         Plan the bucket+lock+KMS with a local backend."
	@echo "  make apply-phase-one   Apply phase-one. Creates the bucket and table."
	@echo "  make phase-two         Switch to the S3 backend and re-init -migrate-state."
	@echo "  make verify            Confirm the migrated state lists the bootstrap resources."
	@echo "  make clean             Remove .bak / .plan / local-state cruft."

phase-one:
	@echo "Phase 1: bootstrap with local state."
	@sed -i.bak 's|# backend "local" {}|backend "local" {}|' versions.tf
	terraform init
	terraform plan -out=phase-one.plan
	@echo "Inspect the plan. Run 'make apply-phase-one' to proceed."

apply-phase-one:
	terraform apply phase-one.plan
	@echo "Phase 1 complete. The bucket and lock table now exist."
	@echo "Run 'make phase-two' to migrate state into the bucket."

phase-two:
	@echo "Phase 2: migrate to S3 backend."
	@sed -i.bak 's|backend "local" {}|# backend "local" {}|' versions.tf
	@sed -i.bak 's|# backend "s3"    {}|backend "s3"    {}|' versions.tf
	@echo
	@echo "Now run:"
	@echo "  terraform init -migrate-state \\"
	@echo "    -backend-config=\"bucket=$$(terraform output -raw bucket_name)\" \\"
	@echo "    -backend-config=\"key=envs/bootstrap/terraform.tfstate\" \\"
	@echo "    -backend-config=\"region=$$(terraform output -raw region 2>/dev/null || echo us-east-1)\" \\"
	@echo "    -backend-config=\"dynamodb_table=$$(terraform output -raw lock_table_name)\" \\"
	@echo "    -backend-config=\"kms_key_id=$$(terraform output -raw kms_key_alias)\" \\"
	@echo "    -backend-config=\"encrypt=true\""
	@echo
	@echo "Then run 'make verify'."

verify:
	terraform state list
	@echo
	@echo "If the above shows the state_backend module's resources, you're good."

clean:
	@rm -f *.plan *.bak terraform.tfstate*
