# Series quest_before.txt

Started 2026-12-08 17:48, commit `8bb94d4+changes`.

- The working copy had changes that aren't in the commit when the series started.
- The project went to the headset once, before the first run; every run started with --no-deploy.

| Run | Result | Attempts | Log | Arguments of quest.py |
|---|---|---|---|---|
| belts | ok | 1 | logs/quest_2026-12-08T17-48-26.log | `--unattended --no-deploy --scene res://benchmarks/play_check.tscn -- --xre-graph-lab --xre-graph-lab-steps=closed,open,open_big2,open_graph100,closed --xre-lab-feature=node_turn=returns --xre-lab-feature=defocus=dim --xre-lab-feature=hover_outline=off --xre-lab-feature=focus=front --xre-lab-feature=graph_space=riser --xre-lab-feature=riser_ports=belts --xre-lab-feature=port_value=parts_and_tags` |
| conn_tags | ok | 1 | logs/quest_2026-12-08T17-51-40.log | `--unattended --no-deploy --scene res://benchmarks/play_check.tscn -- --xre-graph-lab --xre-graph-lab-steps=closed,open,open_big2,open_graph100,closed --xre-lab-feature=node_turn=returns --xre-lab-feature=defocus=dim --xre-lab-feature=hover_outline=off --xre-lab-feature=focus=front --xre-lab-feature=graph_space=riser --xre-lab-feature=riser_ports=connectors --xre-lab-feature=port_value=tags_only` |
| conn_parts | ok | 1 | logs/quest_2026-12-08T17-54-55.log | `--unattended --no-deploy --scene res://benchmarks/play_check.tscn -- --xre-graph-lab --xre-graph-lab-steps=closed,open,open_big2,open_graph100,closed --xre-lab-feature=node_turn=returns --xre-lab-feature=defocus=dim --xre-lab-feature=hover_outline=off --xre-lab-feature=focus=front --xre-lab-feature=graph_space=riser --xre-lab-feature=riser_ports=connectors --xre-lab-feature=port_value=parts_and_tags` |
| cards_merged | ok | 1 | logs/quest_2026-12-08T17-58-11.log | `--unattended --no-deploy --scene res://benchmarks/play_check.tscn -- --xre-graph-lab --xre-graph-lab-steps=closed,open,open_big2,open_graph100,closed --xre-lab-feature=node_turn=returns --xre-lab-feature=defocus=dim --xre-lab-feature=hover_outline=off --xre-lab-feature=focus=front --xre-lab-feature=graph_space=cards --xre-lab-feature=graph_drawing=card_merged --xre-lab-feature=graph_text=merged` |
| cards | ok | 1 | logs/quest_2026-12-08T18-01-24.log | `--unattended --no-deploy --scene res://benchmarks/play_check.tscn -- --xre-graph-lab --xre-graph-lab-steps=closed,open,open_big2,open_graph100,closed --xre-lab-feature=node_turn=returns --xre-lab-feature=defocus=dim --xre-lab-feature=hover_outline=off --xre-lab-feature=focus=front --xre-lab-feature=graph_space=cards` |
