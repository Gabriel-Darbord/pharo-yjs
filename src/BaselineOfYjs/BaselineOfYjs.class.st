"
I say how Yjs for Pharo is loaded.

Without a group, only what reads, changes and writes documents is loaded. `Tests` adds the tests, and `Judge` the comparison with the Yjs of npm, which needs Node.
"
Class {
	#name : 'BaselineOfYjs',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfYjs',
	#package : 'BaselineOfYjs'
}

{ #category : 'baselines' }
BaselineOfYjs >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'Yjs-Core';
				package: 'Yjs-Tests' with: [ spec requires: #( 'Yjs-Core' ) ];
				package: 'Yjs-Judge' with: [ spec requires: #( 'Yjs-Core' ) ].
			spec
				group: 'default' with: #( 'Core' );
				group: 'Core' with: #( 'Yjs-Core' );
				group: 'Tests' with: #( 'Yjs-Tests' );
				group: 'Judge' with: #( 'Yjs-Judge' ) ]
]
