import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

// ==================== APP ====================
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Live Crypto Tracker',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFF0A0E21), // Dark finance theme
        cardColor: const Color(0xFF1D1F33),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Colors.white),
          bodyMedium: TextStyle(color: Colors.white),
        ),
      ),
      home: MultiRepositoryProvider(
        providers: [
          RepositoryProvider(create: (_) => ApiService()),
          RepositoryProvider(create: (_) => ConnectivityService()),
        ],
        child: BlocProvider(
          create: (context) => CryptoBloc(
            apiService: context.read<ApiService>(),
            connectivityService: context.read<ConnectivityService>(),
          )..add(FetchCoins()), // Auto-fetch on launch
          child: const CryptoScreen(),
        ),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

// ==================== MODELS ====================
class Coin {
  final String id;
  final String symbol;
  final String name;
  final double currentPrice;
  final double priceChangePercentage24h;
  final String image_url;

  Coin({
    required this.id,
    required this.symbol,
    required this.name,
    required this.currentPrice,
    required this.priceChangePercentage24h,
    required this.image_url,
  });

  factory Coin.fromJson(Map<String, dynamic> json) {
    return Coin(
      id: json['id'] ?? '',
      symbol: json['symbol'] ?? '',
      name: json['name'] ?? '',
      currentPrice: (json['current_price'] as num?)?.toDouble() ?? 0.0,
      priceChangePercentage24h: (json['price_change_percentage_24h'] as num?)?.toDouble() ?? 0.0,
      image_url: json['image'] ?? '',
    );
  }
}

// ==================== SERVICES ====================
class ApiService {
  final String baseUrl = 'https://api.coingecko.com/api/v3/coins/markets?vs_currency=usd&order=market_cap_desc&per_page=20&page=1&sparkline=false';

  Future<List<Coin>> fetchRemoteCoins() async {
    final response = await http.get(Uri.parse(baseUrl));
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      return data.map((e) => Coin.fromJson(e)).toList();
    }
    throw Exception('Failed to load market data');
  }
}

class ConnectivityService {
  Future<bool> get isConnected async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }
}

// ==================== BLOC ====================
abstract class CoinEvent extends Equatable {
  @override
  List<Object?> get props => [];
}
class FetchCoins extends CoinEvent {}

abstract class CoinState extends Equatable {
  @override
  List<Object?> get props => [];
}
class CoinInitial extends CoinState {}
class CoinLoading extends CoinState {}

class CoinLoaded extends CoinState {
  final List<Coin> coins;
  CoinLoaded(this.coins);

  @override
  List<Object?> get props => [coins];
}

class CoinError extends CoinState {
  final String message;
  final bool isOffline;
  CoinError(this.message, {this.isOffline = false});

  @override
  List<Object?> get props => [message, isOffline];
}

class CryptoBloc extends Bloc<CoinEvent, CoinState> {
  final ApiService apiService;
  final ConnectivityService connectivityService;

  CryptoBloc({
    required this.apiService,
    required this.connectivityService,
  }) : super(CoinInitial()) {

    on<FetchCoins>((event, emit) async {
      emit(CoinLoading());
      
      final connected = await connectivityService.isConnected;

      if (!connected) {
        // No internet -> Immediately show Offline Error
        emit(CoinError('No internet connection. Live data requires a network.', isOffline: true));
        return;
      }

      try {
        // Online -> Fetch from API
        final remoteCoins = await apiService.fetchRemoteCoins();
        emit(CoinLoaded(remoteCoins));
      } catch (e) {
        // Online but API failed (e.g. rate limit)
        emit(CoinError('Failed to fetch data. Pull to refresh.'));
      }
    });
  }
}

// ==================== UI ====================
class CryptoScreen extends StatelessWidget {
  const CryptoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Crypto Market', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<CryptoBloc>().add(FetchCoins());
        },
        child: BlocBuilder<CryptoBloc, CoinState>(
          builder: (context, state) {
            if (state is CoinLoading) {
              return const Center(child: CircularProgressIndicator(color: Colors.white));
            }

            if (state is CoinError) {
              return _buildErrorUI(context, state.message, state.isOffline);
            }

            if (state is CoinLoaded) {
              return ListView.builder(
                itemCount: state.coins.length,
                itemBuilder: (context, index) {
                  final coin = state.coins[index];
                  final isUp = coin.priceChangePercentage24h >= 0;

                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.network(
                          coin.image_url,
                          width: 40,
                          height: 40,
                          errorBuilder: (_, __, ___) => const Icon(Icons.currency_bitcoin, size: 40, color: Colors.amber),
                        ),
                      ),
                      title: Text(
                        coin.name,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      subtitle: Text(coin.symbol.toUpperCase()),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '\$${coin.currentPrice.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(isUp ? Icons.arrow_drop_up : Icons.arrow_drop_down, color: isUp ? Colors.green : Colors.red, size: 20),
                              Text(
                                '${coin.priceChangePercentage24h.toStringAsFixed(2)}%',
                                style: TextStyle(
                                  color: isUp ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  // Dedicated Error / Offline UI Widget
  Widget _buildErrorUI(BuildContext context, String message, bool isOffline) {
    return ListView( // Wrapped in ListView to allow pull-to-refresh even on error screen
      children: [
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.8,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isOffline ? Icons.wifi_off : Icons.error_outline,
                  size: 80,
                  color: isOffline ? Colors.redAccent : Colors.grey,
                ),
                const SizedBox(height: 16),
                Text(
                  isOffline ? 'You are Offline' : 'Something went wrong',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => context.read<CryptoBloc>().add(FetchCoins()),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}