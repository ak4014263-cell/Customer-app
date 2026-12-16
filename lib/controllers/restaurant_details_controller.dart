import 'dart:async';
import 'dart:developer';
import 'package:customer/constant/constant.dart';
import 'package:customer/constant/show_toast_dialog.dart';
import 'package:customer/models/AttributesModel.dart';
import 'package:customer/models/cart_product_model.dart';
import 'package:customer/models/coupon_model.dart';
import 'package:customer/models/favourite_item_model.dart';
import 'package:customer/models/favourite_model.dart';
import 'package:customer/models/product_model.dart';
import 'package:customer/models/vendor_category_model.dart';
import 'package:customer/models/vendor_model.dart';
import 'package:customer/services/cart_provider.dart';
import 'package:customer/services/firestore_cache_metrics.dart';
import 'package:customer/services/firestore_read_cache.dart';
import 'package:customer/services/menu_cache_repository.dart';
import 'package:customer/services/socket_service.dart';
import 'package:customer/utils/fire_store_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:get/get.dart';

class RestaurantDetailsController extends GetxController {
  Rx<TextEditingController> searchEditingController = TextEditingController().obs;

  RxBool isLoading = true.obs;
  Rx<PageController> pageController = PageController().obs;
  RxInt currentPage = 0.obs;

  RxBool isVag = false.obs;
  RxBool isNonVag = false.obs;
  RxBool isMenuOpen = false.obs;
  RxString focusedProductId = ''.obs;

  /// "Take me to this dish" request, for example from a cart line. Unlike [focusedProductId] it keeps
  /// the full menu visible and only scrolls to the dish's section.
  final RxInt scrollRequestTick = 0.obs;
  String scrollToProductId = '';
  String scrollToCategoryId = '';
  RxString highlightedProductId = ''.obs;

  /// The navigation arguments already applied, so a rebuild never re-applies them.
  Object? handledFocusArgs;

  RxList<FavouriteModel> favouriteList = <FavouriteModel>[].obs;
  RxList<FavouriteItemModel> favouriteItemList = <FavouriteItemModel>[].obs;
  RxList<ProductModel> allProductList = <ProductModel>[].obs;
  RxList<ProductModel> productList = <ProductModel>[].obs;
  RxList<VendorCategoryModel> vendorCategoryList = <VendorCategoryModel>[].obs;

  RxList<CouponModel> couponList = <CouponModel>[].obs;

  StreamSubscription? _cartSubscription;
  Timer? _sliderTimer;
  Timer? _menuRefreshTimer;
  void Function()? _stopMenuUpdates;
  bool _productsLoaded = false;

  @override
  void onInit() {
    getArgument();
    // Stock / menu edits made in the admin panel or by orders arrive live.
    _stopMenuUpdates = SocketService().on('menu.updated', (data) {
      if (data is! Map) return;
      final id = vendorModel.value.id?.toString();
      if (id == null || id.isEmpty || data['vendorId']?.toString() != id) return;
      _menuRefreshTimer?.cancel();
      _menuRefreshTimer = Timer(const Duration(milliseconds: 600), () => refreshMenu());
    });
    super.onInit();
  }

  @override
  void onClose() {
    _stopMenuUpdates?.call();
    _menuRefreshTimer?.cancel();
    _cartSubscription?.cancel();
    _sliderTimer?.cancel();
    super.onClose();
  }

  void animateSlider() {
    _sliderTimer?.cancel();
    if (vendorModel.value.photos != null && vendorModel.value.photos!.isNotEmpty) {
      _sliderTimer = Timer.periodic(const Duration(seconds: 2), (Timer timer) {
        if (currentPage < vendorModel.value.photos!.length - 1) {
          currentPage++;
        } else {
          currentPage.value = 0;
        }

        if (pageController.value.hasClients) {
          pageController.value.animateToPage(
            currentPage.value,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeIn,
          );
        }
      });
    }
  }

  Rx<VendorModel> vendorModel = VendorModel().obs;

  final CartProvider cartProvider = CartProvider();

  Future<void> getArgument() async {
    _cartSubscription?.cancel();
    _cartSubscription = cartProvider.cartStream.listen(
      (event) async {
        cartItem.clear();
        cartItem.addAll(event);
      },
    );
    await syncFromArguments(force: true);
  }

  /// Safe to call when the screen is reused (GetX autoRemove: false).
  /// Reloads only when the vendor changes or [force] is true.
  Future<void> syncFromArguments({bool force = false}) async {
    dynamic argumentData = Get.arguments;
    if (argumentData == null || argumentData['vendorModel'] == null) return;

    final incoming = argumentData['vendorModel'] as VendorModel;
    final incomingProductId = argumentData['productId']?.toString() ?? '';
    final scrollProduct = argumentData['scrollToProductId']?.toString() ?? '';
    final scrollCategory = argumentData['categoryId']?.toString() ?? '';
    
    handledFocusArgs = argumentData;
    focusedProductId.value = incomingProductId;
    if (scrollProduct.isEmpty) {
      highlightedProductId.value = '';
    }
    if (incomingProductId.isEmpty) {
      searchEditingController.value.clear();
      isVag.value = false;
      isNonVag.value = false;
    }
    final sameVendor = vendorModel.value.id == incoming.id && _productsLoaded;
    
    if (sameVendor && !force) {
      _applyFocusedProduct();
      if (incomingProductId.isEmpty && (scrollProduct.isNotEmpty || scrollCategory.isNotEmpty)) {
        // An earlier visit may have narrowed the menu to a single searched dish; show it all again.
        filterRecord();
        _requestScroll(scrollProduct, scrollCategory);
      }
      return;
    }

    isLoading.value = true;
    vendorModel.value = incoming;
    FirestoreReadCache.putVendor(vendorModel.value);
    allProductList.clear();
    productList.clear();
    vendorCategoryList.clear();
    _productsLoaded = false;

    animateSlider();
    statusCheck();

    await getProduct();

    isLoading.value = false;
    if (incomingProductId.isEmpty) {
      _requestScroll(scrollProduct, scrollCategory);
    }
    await getFavouriteList();
    update();
  }

  /// Asks the menu to scroll to a dish, or to its section when the dish itself is not listed.
  void _requestScroll(String productId, String categoryId) {
    if (productId.isEmpty && categoryId.isEmpty) return;

    var category = categoryId;
    final product = productId.isEmpty ? null : allProductList.firstWhereOrNull((p) => p.id == productId);
    if (product != null && (product.categoryID ?? '').isNotEmpty) {
      category = product.categoryID!; // the live menu is more trustworthy than a stale cart line
    } else if (category.isEmpty) {
      category = '__uncategorized__'; // how the menu groups dishes that have no section
    }

    // Move the selected dish and its category to the top of the menu so it is immediately visible.
    final catIdx = vendorCategoryList.indexWhere((c) => c.id == category);
    if (catIdx > 0) {
      final cat = vendorCategoryList.removeAt(catIdx);
      vendorCategoryList.insert(0, cat);
    }
    if (productId.isNotEmpty) {
      final prodIdx = productList.indexWhere((p) => p.id == productId);
      if (prodIdx > 0) {
        final prod = productList.removeAt(prodIdx);
        productList.insert(0, prod);
      }
    }

    highlightedProductId.value = productId;
    scrollToProductId = productId;
    scrollToCategoryId = category;
    scrollRequestTick.value++;
    
    // Auto-clear highlight after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (highlightedProductId.value == productId) {
        highlightedProductId.value = '';
      }
    });
  }

  /// Called by the menu once it has scrolled, so the request is not replayed later.
  void consumeScrollRequest(String productId, String categoryId) {
    if (scrollToProductId == productId && scrollToCategoryId == categoryId) {
      scrollToProductId = '';
      scrollToCategoryId = '';
    }
  }

  void _applyFocusedProduct() {
    final targetId = focusedProductId.value.trim();
    if (targetId.isEmpty) return;

    var idx = allProductList.indexWhere((p) => p.id == targetId);
    if (idx == -1) {
      final argProduct = Get.arguments is Map ? Get.arguments['productModel'] : null;
      if (argProduct is ProductModel && argProduct.id == targetId) {
        allProductList.insert(0, argProduct);
        idx = 0;
      } else {
        ShowToastDialog.showToast("Selected item is currently unavailable.");
        return;
      }
    }

    final target = allProductList[idx];
    isVag.value = false;
    isNonVag.value = false;
    searchEditingController.value.text = target.name ?? '';

    final catIdx = vendorCategoryList.indexWhere((c) => c.id == target.categoryID);
    if (catIdx > 0) {
      final cat = vendorCategoryList.removeAt(catIdx);
      vendorCategoryList.insert(0, cat);
    }

    productList.value = [target];
    update();
  }

  Future<void> getProduct({bool forceRefresh = false}) async {
    // Guard against duplicate concurrent loads from rebuilds / re-entry.
    if (_productsLoaded && !forceRefresh && productList.isNotEmpty) {
      return;
    }

    final vendorId = vendorModel.value.id.toString();
    if (!forceRefresh) {
      final cached = await FireStoreUtils.getProductByVendorId(
        vendorId,
        menuVersion: vendorModel.value.menuVersion,
        forceRefresh: false,
      );
      if (cached.isNotEmpty) {
        allProductList.value = cached;
        productList.value = cached;
        await _loadCategoriesForProducts();
        _productsLoaded = true;
        _applyFocusedProduct();
        isLoading.value = false;
        update();
        if (kDebugMode) {
          FirestoreCacheMetrics.log('restaurant_menu_instant', data: {
            'vendorId': vendorId,
            'products': productList.length,
            'categories': vendorCategoryList.length,
          });
        }
        // Silently revalidate in background so newly published items still appear.
        // ignore: unawaited_futures
        _refreshMenuInBackground(vendorId);
        return;
      }
    }

    final value = await FireStoreUtils.getProductByVendorId(
      vendorId,
      menuVersion: vendorModel.value.menuVersion,
      forceRefresh: true,
    );

    allProductList.value = value;
    productList.value = value;

    await _loadCategoriesForProducts();
    _productsLoaded = true;
    _applyFocusedProduct();

    if (kDebugMode) {
      FirestoreCacheMetrics.log('restaurant_menu_ready', data: {
        'vendorId': vendorId,
        'products': productList.length,
        'categories': vendorCategoryList.length,
      });
    }
  }

  Future<void> _refreshMenuInBackground(String vendorId) async {
    try {
      final fresh = await FireStoreUtils.getProductByVendorId(
        vendorId,
        menuVersion: vendorModel.value.menuVersion,
        forceRefresh: true,
      );
      if (vendorModel.value.id.toString() != vendorId) return;
      if (fresh.isEmpty && allProductList.isNotEmpty) return;
      final oldIds = allProductList.map((e) => '${e.id}:${e.price}:${e.disPrice}:${e.publish}').join(',');
      final newIds = fresh.map((e) => '${e.id}:${e.price}:${e.disPrice}:${e.publish}').join(',');
      if (oldIds != newIds) {
        allProductList.value = fresh;
        if (searchEditingController.value.text.trim().isEmpty) {
          productList.value = fresh;
        }
        await _loadCategoriesForProducts();
        update();
      }
    } catch (_) {}
  }

  /// Unique category IDs only — avoids N+1 reads (one per product).
  Future<void> _loadCategoriesForProducts() async {
    vendorCategoryList.clear();
    final uniqueIds = productList
        .map((e) => e.categoryID)
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();

    // Prefer session category cache (single published-categories fetch).
    final allCats = await FirestoreReadCache.getAllPublishedCategories();
    final byId = {for (final c in allCats) if (c.id != null) c.id!: c};

    final resolved = <VendorCategoryModel>[];
    for (final id in uniqueIds) {
      final fromAll = byId[id];
      if (fromAll != null) {
        resolved.add(fromAll);
        continue;
      }
      final single = await FireStoreUtils.getVendorCategoryById(id);
      if (single != null) {
        resolved.add(single);
        continue;
      }
      // Keep products visible even if category doc is missing/unpublished.
      resolved.add(VendorCategoryModel(id: id, title: "Menu"));
    }

    final hasOrphans = productList.any(
      (p) => p.categoryID == null || p.categoryID!.trim().isEmpty,
    );
    if (hasOrphans) {
      resolved.add(VendorCategoryModel(id: '__uncategorized__', title: "Menu"));
      for (final p in productList) {
        if (p.categoryID == null || p.categoryID!.trim().isEmpty) {
          p.categoryID = '__uncategorized__';
        }
      }
    }

    vendorCategoryList.assignAll(resolved);
  }

  /// Pull-to-refresh / manual reload bypasses TTL and version cache.
  Future<void> refreshMenu() async {
    final vendorId = vendorModel.value.id.toString();
    await MenuCacheRepository.instance.invalidate(vendorId);
    // Refresh vendor doc so menuVersion stays accurate after restaurant edits.
    final freshVendor = await FireStoreUtils.fetchVendorByIdRaw(vendorId);
    if (freshVendor != null) {
      vendorModel.value = freshVendor;
      FirestoreReadCache.putVendor(freshVendor);
    }
    _productsLoaded = false;
    await getProduct(forceRefresh: true);
    update();
  }

  void searchProduct(String name) {
    filterRecord();
  }

  void filterRecord() {
    final q = searchEditingController.value.text.trim().toLowerCase();
    Iterable<ProductModel> base = allProductList;

    if (isVag.value == true && isNonVag.value == false) {
      base = base.where((p0) => p0.nonveg == false);
    } else if (isVag.value == false && isNonVag.value == true) {
      base = base.where((p0) => p0.nonveg == true);
    }

    if (q.isNotEmpty) {
      base = base.where((p0) =>
          (p0.name ?? '').toLowerCase().contains(q) ||
          (p0.description ?? '').toLowerCase().contains(q));
    }

    productList.value = base.toList();
    update();
  }

  Future<List<ProductModel>> getProductByCategory(VendorCategoryModel vendorCategoryModel) async {
    return productList.where((p0) => p0.categoryID == vendorCategoryModel.id).toList();
  }

  Future<void> getFavouriteList() async {
    if (Constant.userModel != null) {
      await FireStoreUtils.getFavouriteRestaurant().then(
        (value) {
          favouriteList.value = value;
        },
      );

      await FireStoreUtils.getFavouriteItem().then(
        (value) {
          favouriteItemList.value = value;
        },
      );

      await FireStoreUtils.getOfferByVendorId(vendorModel.value.id.toString()).then(
        (value) {
          couponList.value = value;
        },
      );
    }
    await getAttributeData();
    update();
  }

  RxBool isOpen = false.obs;

  void statusCheck() {
    // Same rule as the restaurant cards and the backend, so the label never disagrees with checkout.
    isOpen.value = Constant.statusCheckOpenORClose(vendorModel: vendorModel.value);
  }

  bool isCurrentDateInRange(DateTime startDate, DateTime endDate) {
    print(startDate);
    print(endDate);
    final currentDate = DateTime.now();
    print(currentDate);
    return currentDate.isAfter(startDate) && currentDate.isBefore(endDate);
  }

  RxList<AttributesModel> attributesList = <AttributesModel>[].obs;
  RxList selectedVariants = [].obs;
  RxList selectedIndexVariants = [].obs;
  RxList selectedIndexArray = [].obs;

  RxList selectedAddOns = [].obs;

  RxInt quantity = 1.obs;

  String calculatePrice(ProductModel productModel) {
    String mainPrice = "0";
    String variantPrice = "0";
    String adOnsPrice = "0";

    if (productModel.itemAttribute != null) {
      final matchingVariants = productModel.itemAttribute!.variants!.where((element) => element.variantSku == selectedVariants.join('-'));
      if (matchingVariants.isNotEmpty) {
        variantPrice =
            Constant.productCommissionPrice(vendorModel.value, matchingVariants.first.variantPrice ?? '0');
      } else if (productModel.itemAttribute!.variants!.isNotEmpty) {
        // Fallback to first variant if no exact match found
        variantPrice =
            Constant.productCommissionPrice(vendorModel.value, productModel.itemAttribute!.variants!.first.variantPrice ?? '0');
      } else {
        // Fallback to base product price
        String price = Constant.productCommissionPrice(vendorModel.value, productModel.price.toString());
        String disPrice = (double.tryParse(productModel.disPrice.toString()) ?? 0.0) <= 0 ? "0" : Constant.productCommissionPrice(vendorModel.value, productModel.disPrice.toString());
        variantPrice = (double.tryParse(disPrice) ?? 0.0) <= 0 ? price : disPrice;
      }
    } else {
      String price = Constant.productCommissionPrice(vendorModel.value, productModel.price.toString());
      String disPrice = (double.tryParse(productModel.disPrice.toString()) ?? 0.0) <= 0 ? "0" : Constant.productCommissionPrice(vendorModel.value, productModel.disPrice.toString());
      if ((double.tryParse(disPrice) ?? 0.0) <= 0) {
        variantPrice = price;
      } else {
        variantPrice = disPrice;
      }
    }

    for (int i = 0; i < productModel.addOnsPrice!.length; i++) {
      if (selectedAddOns.contains(productModel.addOnsTitle![i]) == true) {
        adOnsPrice = (double.parse(adOnsPrice.toString()) + double.parse(Constant.productCommissionPrice(vendorModel.value, productModel.addOnsPrice![i].toString()))).toString();
      }
    }
    adOnsPrice = (quantity.value * double.parse(adOnsPrice)).toString();
    mainPrice = ((double.parse(variantPrice.toString()) * double.parse(quantity.value.toString())) + double.parse(adOnsPrice.toString())).toString();
    return mainPrice;
  }

  Future<void> getAttributeData() async {
    await FireStoreUtils.getAttributes().then((value) {
      if (value != null) {
        attributesList.value = value;
      }
    });
  }

  Future<void> addToCart({
    required ProductModel productModel,
    required String price,
    required String discountPrice,
    required bool isIncrement,
    required int quantity,
    VariantInfo? variantInfo,
  }) async {
    CartProductModel cartProductModel = CartProductModel();

    String adOnsPrice = "0";
    final addOnPrices = productModel.addOnsPrice ?? [];
    final addOnTitles = productModel.addOnsTitle ?? [];
    for (int i = 0; i < addOnPrices.length && i < addOnTitles.length; i++) {
      if (selectedAddOns.contains(addOnTitles[i]) == true && addOnPrices[i] != '0') {
        adOnsPrice = ((double.tryParse(adOnsPrice) ?? 0.0) +
                (double.tryParse(Constant.productCommissionPrice(vendorModel.value, addOnPrices[i].toString())) ?? 0.0))
            .toString();
      }
    }

    if (variantInfo != null) {
      cartProductModel.id = "${productModel.id ?? ''}~${variantInfo.variantId.toString()}";
      cartProductModel.name = productModel.name ?? '';
      cartProductModel.photo = productModel.photo ?? '';
      cartProductModel.categoryId = productModel.categoryID ?? '';
      cartProductModel.price = price;
      cartProductModel.discountPrice = discountPrice;
      cartProductModel.vendorID = vendorModel.value.id;
      cartProductModel.quantity = quantity;
      cartProductModel.variantInfo = variantInfo;
      cartProductModel.extrasPrice = adOnsPrice;
      cartProductModel.extras = selectedAddOns.isEmpty ? [] : selectedAddOns;
      cartProductModel.taxSetting =
          Constant.taxScope == "order" ? [] : Constant.taxProductList?.where((activeTax) => productModel.taxSetting?.any((productTax) => productTax.id == activeTax.id) ?? false).toList();
    } else {
      cartProductModel.id = productModel.id ?? '';
      cartProductModel.name = productModel.name ?? '';
      cartProductModel.photo = productModel.photo ?? '';
      cartProductModel.categoryId = productModel.categoryID ?? '';
      cartProductModel.price = price;
      cartProductModel.discountPrice = discountPrice;
      cartProductModel.vendorID = vendorModel.value.id;
      cartProductModel.quantity = quantity;
      cartProductModel.variantInfo = VariantInfo();
      cartProductModel.extrasPrice = adOnsPrice;
      cartProductModel.extras = selectedAddOns.isEmpty ? [] : selectedAddOns;
      cartProductModel.taxSetting =
          Constant.taxScope == "order" ? [] : Constant.taxProductList?.where((activeTax) => productModel.taxSetting?.any((productTax) => productTax.id == activeTax.id) ?? false).toList();
    }

    if (isIncrement) {
      await cartProvider.addToCart(Get.context!, cartProductModel, quantity);
    } else {
      await cartProvider.removeFromCart(cartProductModel, quantity);
    }
    log("===> new ${cartItem.length}");
    update();
  }
}
