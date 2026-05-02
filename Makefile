.PHONY: deploy-minimal deploy-production destroy-minimal fmt validate plan-production docs

AWS_REGION ?= us-east-1
CLUSTER_NAME ?= llm-platform

deploy-minimal:
	cd examples/minimal && \
	terraform init && \
	terraform apply -var="aws_region=$(AWS_REGION)" -var="cluster_name=$(CLUSTER_NAME)"

deploy-production:
	cd examples/production && \
	terraform init && \
	terraform apply -var="aws_region=$(AWS_REGION)" -var="cluster_name=$(CLUSTER_NAME)"

destroy-minimal:
	cd examples/minimal && \
	terraform destroy -var="aws_region=$(AWS_REGION)" -var="cluster_name=$(CLUSTER_NAME)"

fmt:
	terraform fmt -recursive .

validate:
	@for dir in modules/*/; do \
		echo "Validating $$dir"; \
		cd "$$dir" && terraform init -backend=false -input=false && terraform validate; \
		cd ../..; \
	done

plan-production:
	cd examples/production && \
	terraform plan -var="aws_region=$(AWS_REGION)" -var="cluster_name=$(CLUSTER_NAME)"

docs:
	@echo "Module documentation:"
	@for dir in modules/*/; do \
		echo "\n### $$(basename $$dir)"; \
		terraform-docs markdown "$$dir" 2>/dev/null || echo "  (install terraform-docs for auto-docs)"; \
	done
