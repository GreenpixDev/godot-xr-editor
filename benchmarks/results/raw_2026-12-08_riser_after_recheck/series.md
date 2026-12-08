# Series quest_after.txt

Started 2026-12-08 21:08, commit `8bb94d4+changes`.

- The working copy had changes that aren't in the commit when the series started.
- Started with --no-deploy: the headset had the copy of an earlier start, not necessarily this commit.

| Run | Result | Attempts | Log | Arguments of quest.py |
|---|---|---|---|---|
| conn_tags | ok | 1 | logs/quest_2026-12-08T21-08-56.log | `--unattended --no-deploy --scene res://benchmarks/play_check.tscn -- --xre-graph-lab --xre-graph-lab-steps=closed,open,open_big2,open_graph100,closed --xre-lab-feature=node_turn=returns --xre-lab-feature=defocus=dim --xre-lab-feature=hover_outline=off --xre-lab-feature=focus=front --xre-lab-feature=graph_space=riser --xre-lab-feature=riser_ports=connectors --xre-lab-feature=port_value=tags_only` |
| conn_tags_graph | ok | 1 | logs/quest_2026-12-08T21-12-17.log | `--unattended --no-deploy --scene res://benchmarks/play_check.tscn -- --xre-graph-lab --xre-graph-lab-steps=closed,open,open_big2,open_graph100,closed --xre-lab-feature=node_turn=returns --xre-lab-feature=defocus=dim --xre-lab-feature=hover_outline=off --xre-lab-feature=focus=front --xre-lab-feature=graph_space=riser --xre-lab-feature=riser_ports=connectors --xre-lab-feature=port_value=tags_only --xre-lab-feature=tag_drawing=per_graph` |
