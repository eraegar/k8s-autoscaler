SHELL := /usr/bin/env bash

.PHONY: test validate build deploy load load-job node-autoscaler node-scale-test watch

test:
	./tests/test_app.sh

validate:
	./tests/validate-manifests.sh

build:
	./scripts/build-image.sh

deploy:
	./scripts/deploy.sh

load:
	./scripts/load-test.sh

load-job:
	./scripts/run-load-job.sh

node-autoscaler:
	./scripts/node-autoscaler.sh

node-scale-test:
	./scripts/run-node-scale-test.sh

watch:
	./scripts/watch-scaling.sh
