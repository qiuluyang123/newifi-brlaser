#
# brlaser - CUPS driver for Brother GDI laser printers (DCP-7080D etc.)
# Adapted for ImmortalWrt 25.12.2 (ramips/mt7621, apk, cups 2.3.3)
# Upstream: https://github.com/pdewacht/brlaser (commit 2a49e32, v6)
#
# Based on the OpenWrt community Makefile (hackpascal / lunatickochiya),
# updated to pin the upstream commit that includes DCP-7080D + Duplex rotated.
#
# This is free software, licensed under the GNU General Public License v2.

include $(TOPDIR)/rules.mk

PKG_NAME:=brlaser
PKG_VERSION:=6
PKG_RELEASE:=1

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/pdewacht/brlaser.git
PKG_SOURCE_VERSION:=2a49e3287c70c254e7e3ac9dabe9d6a07218c3fa
PKG_SOURCE_DATE:=2023-02-20
PKG_SOURCE_SUBDIR:=$(PKG_NAME)-$(PKG_VERSION)
PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION)-$(PKG_SOURCE_VERSION).tar.gz

include $(INCLUDE_DIR)/package.mk
include $(INCLUDE_DIR)/cmake.mk

# brlaser's CMakeLists.txt calls cups-config for CUPS paths/flags/libs.
# ImmortalWrt's libcups does NOT ship cups-config, so we supply all values
# explicitly via CMake cache variables and a harmless stub for CUPS_CONFIG.
CMAKE_OPTIONS += \
	-DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
	-DCUPS_CONFIG=$(CURDIR)/files/cups-config-stub \
	-DCUPS_DATA_DIR=/usr/share/cups \
	-DCUPS_SERVER_BIN=/usr/lib/cups \
	-DCUPS_CFLAGS="-I$(STAGING_DIR)/usr/include" \
	-DCUPS_LDFLAGS="-L$(STAGING_DIR)/usr/lib" \
	-DCUPS_LIBS="-lcupsimage -lcups"

define Package/brlaser
	SECTION:=print
	CATEGORY:=Printing and Imaging
	TITLE:=CUPS driver for Brother DCP-7080D and other Brother laser printers
	DEPENDS:=+libcupsimage +libstdcpp
	URL:=https://github.com/pdewacht/brlaser
endef

define Package/brlaser/description
	brlaser is a CUPS filter (rastertobrlaser) for Brother GDI laser
	printers that do not support PCL/PostScript. This build includes the
	DCP-7080D PPD (br7080d.ppd) with duplex printing support.
endef

define Package/brlaser/install
	$(INSTALL_DIR) $(1)/usr/lib/cups/filter
	$(INSTALL_BIN) $(PKG_INSTALL_DIR)/usr/lib/cups/filter/rastertobrlaser \
		$(1)/usr/lib/cups/filter/
	$(INSTALL_DIR) $(1)/usr/share/cups/drv
	$(INSTALL_DATA) $(PKG_INSTALL_DIR)/usr/share/cups/drv/brlaser.drv \
		$(1)/usr/share/cups/drv/
	$(INSTALL_DIR) $(1)/usr/share/ppd/Brother
	(cd $(PKG_BUILD_DIR) && ppdc brlaser.drv)
	$(CP) $(PKG_BUILD_DIR)/ppd/*.ppd $(1)/usr/share/ppd/Brother/
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/brlaser-set-cups-filter-permission \
		$(1)/etc/uci-defaults/
endef

$(eval $(call BuildPackage,brlaser))
