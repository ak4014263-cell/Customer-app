import 'dart:io';

import 'package:customer/constant/constant.dart';
import 'package:customer/controllers/live_tracking_controller.dart';
import 'package:customer/themes/app_them_data.dart';
import 'package:customer/utils/dark_theme_provider.dart';
import 'package:flutter/material.dart';

import 'package:flutter_map/flutter_map.dart' as flutterMap;
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:latlong2/latlong.dart' as location;
import 'package:provider/provider.dart';

class LiveTrackingScreen extends StatelessWidget {
  const LiveTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
        init: LiveTrackingController(),
        builder: (controller) {
          return Scaffold(
            backgroundColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
            appBar: AppBar(
              backgroundColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
              centerTitle: false,
              titleSpacing: 0,
            ),
            body: controller.isLoading.value
                ? Constant.loader()
                : Column(
                    children: [
                      if (!controller.driverLocationAvailable.value &&
                          (controller.orderModel.value.driverID?.isNotEmpty ?? false))
                        MaterialBanner(
                          content: const Text('Driver live location temporarily unavailable'),
                          backgroundColor: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey200,
                          actions: const [SizedBox.shrink()],
                        ),
                      Expanded(
                        child: Constant.selectedMapType == 'osm'
                            ? flutterMap.FlutterMap(
                                mapController: controller.osmMapController,
                                options: flutterMap.MapOptions(
                                  initialCenter: location.LatLng(
                                      controller.driverUserModel.value.location?.latitude ?? 20.5937,
                                      controller.driverUserModel.value.location?.longitude ?? 78.9629),
                                  initialZoom: 10,
                                ),
                                children: [
                                  flutterMap.TileLayer(
                                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    userAgentPackageName:
                                        Platform.isAndroid ? 'com.foodies.customer.customer' : 'com.foodies.customer.customer',
                                  ),
                                  flutterMap.MarkerLayer(markers: controller.orderModel.value.id == null ? [] : controller.osmMarkers),
                                  if (controller.routePoints.isNotEmpty)
                                    flutterMap.PolylineLayer(
                                      polylines: [
                                        flutterMap.Polyline(
                                          points: controller.routePoints,
                                          strokeWidth: 5.0,
                                          color: Colors.blue,
                                        ),
                                      ],
                                    ),
                                ],
                              )
                            : Obx(
                                () => GoogleMap(
                                  padding: EdgeInsets.only(top: 300),
                                  myLocationEnabled: true,
                                  myLocationButtonEnabled: true,
                                  mapType: MapType.terrain,
                                  zoomControlsEnabled: false,
                                  polylines: Set<Polyline>.of(controller.polyLines.values),
                                  markers: Set<Marker>.of(controller.markers.values),
                                  onMapCreated: (GoogleMapController mapController) {
                                    controller.mapController = mapController;
                                  },
                                  initialCameraPosition: CameraPosition(
                                    zoom: 15,
                                    target: LatLng(
                                      controller.driverUserModel.value.location?.latitude ??
                                          controller.orderModel.value.shiprocket?.rider?.lat ??
                                          controller.orderModel.value.vendor?.latitude ??
                                          controller.orderModel.value.address?.location?.latitude ??
                                          28.581554,
                                      controller.driverUserModel.value.location?.longitude ??
                                          controller.orderModel.value.shiprocket?.rider?.lng ??
                                          controller.orderModel.value.vendor?.longitude ??
                                          controller.orderModel.value.address?.location?.longitude ??
                                          77.438719,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
          );
        });
  }
}
