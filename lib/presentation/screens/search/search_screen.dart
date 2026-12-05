import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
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
    return BlocProvider(
      create: (_) => getIt<SearchCubit>(),
      child: Builder(
        builder: (context) {
          return AppScaffold(
            title: 'Поиск',
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Имя пользователя или группа',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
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
                        return const Center(child: Text('Введите запрос'));
                      }
                      if (state.results.isEmpty) {
                        return const Center(child: Text('Ничего не найдено'));
                      }
                      return ListView.separated(
                        itemCount: state.results.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final hit = state.results[index];
                          return ListTile(
                            leading: Icon(
                              hit.isUser ? Icons.person : Icons.group,
                            ),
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
