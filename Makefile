DOCKER ?= docker
ZIG_VERSION ?= 0.17.1
TEST_LINUX_IMAGE ?= zity-test-linux

.PHONY: test test-linux

test: test-linux

test-linux:
	$(DOCKER) build --build-arg ZIG_VERSION=$(ZIG_VERSION) -t $(TEST_LINUX_IMAGE) -f docker/test.Dockerfile docker
	$(DOCKER) run --rm --mount "type=bind,source=$(CURDIR),target=/source,readonly" $(TEST_LINUX_IMAGE)
