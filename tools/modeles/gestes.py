"""Refait les gestes d'un personnage déjà construit, sans ses maillages ni ses textures.
Usage : python3 gestes.py entree.blend sortie.glb
Puis apparence/assembler_gestes.gd range la sortie dans apparence/gestes/."""
import os
import sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import anims


def refaire(entree, sortie):
    bpy.ops.wm.open_mainfile(filepath=entree)
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    arm.animation_data_clear()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    anims.make(arm, quotidien=True)
    for o in list(bpy.data.objects):   # après le calcul : la corpulence est lue sur les maillages
        if o != arm:
            bpy.data.objects.remove(o)
    bpy.context.scene.render.fps = anims.FPS
    bpy.ops.export_scene.gltf(filepath=sortie, export_format='GLB', export_animation_mode='ACTIONS', export_yup=True,
                              export_force_sampling=False, export_optimize_animation_size=True)


if __name__ == '__main__':
    refaire(*sys.argv[1:3])
