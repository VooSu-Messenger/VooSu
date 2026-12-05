import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/presentation/screens/search/search_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider(
      create: (_) => getIt<SearchCubit>(),
      child: Builder(
        builder: (context) {
          return AppScaffold(
            title: l10n.search,
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: l10n.searchHint,
                      prefixIcon: const Icon(Icons.search),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) =>
                        context.read<SearchCubit>().setQuery(value),
                  ),
                ),
                Expanded(
                  child: BlocBuilder<SearchCubit, SearchState>(
                    builder: (context, state) {
                      if (state.loading && state.results.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (state.error != null && state.results.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              state.error!,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }
                      if (state.query.trim().isEmpty) {
                        return Center(child: Text(l10n.enterQuery));
                      }
                      if (state.results.isEmpty) {
                        return Center(child: Text(l10n.nothingFound));
                      }
                      return ListView.separated(
                        itemCount: state.results.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final hit = state.results[index];
                          return ListTile(
                            leading: const Icon(Icons.person),
                            title: Text(hit.title),
                            subtitle: Text(hit.topicId),
                            onTap: () => context.push(
                              '/chat/${Uri.encodeComponent(hit.topicId)}?title=${Uri.encodeComponent(hit.title)}',
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
