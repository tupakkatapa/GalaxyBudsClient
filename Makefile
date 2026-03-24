ANDROID_PROJECT = GalaxyBudsClient.Android/GalaxyBudsClient.Android.csproj
ANDROID_TFM = net10.0-android36.1
ANDROID_OUT = GalaxyBudsClient.Android/bin

DOTNET_PUBLISH = dotnet publish $(ANDROID_PROJECT) -f $(ANDROID_TFM) \
	-p:EmbedAssembliesIntoApk=true \
	-p:IsAndroid=true \
	-p:AndroidSdkDirectory=$(ANDROID_SDK_ROOT)

.PHONY: help build-android build-android-debug clean-android
.DEFAULT_GOAL := help

build-android: ## Build full release APK
	$(DOTNET_PUBLISH) -c Release -p:NoDemo=true -p:AndroidPackageFormats=apk

build-android-debug: ## Build full debug APK
	$(DOTNET_PUBLISH) -c Debug -p:NoDemo=true -p:AndroidPackageFormats=apk

clean-android: ## Clean Android build artifacts
	rm -rf $(ANDROID_OUT)

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*##' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  %-22s %s\n", $$1, $$2}'
