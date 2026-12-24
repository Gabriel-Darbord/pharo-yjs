"
I say how Yjs for Pharo is loaded.

Without a group, only what reads, changes and writes documents is loaded. The other groups are:

- `Network`: the client and the server, with the WebSockets of Zinc.
- `Tests` and `NetworkTests`: the tests.
- `Judge`: the comparison with the Yjs of npm, which needs Node.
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
				package: 'Yjs-Network' with: [ spec requires: #( 'Yjs-Core' ) ];
				package: 'Yjs-WebSocket' with: [ spec requires: #( 'Yjs-Network' 'Zinc-WebSocket-Core' ) ];
				package: 'Zinc-WebSocket-Core' with: [ spec repository: 'github://svenvc/zinc:' , self commitOfZinc , '/repository' ].
			spec
				package: 'Yjs-Tests' with: [ spec requires: #( 'Yjs-Core' ) ];
				package: 'Yjs-Network-Tests' with: [ spec requires: #( 'Yjs-Network' 'Yjs-Tests' ) ];
				package: 'Yjs-WebSocket-Tests' with: [ spec requires: #( 'Yjs-WebSocket' 'Yjs-Network-Tests' ) ];
				package: 'Yjs-Judge' with: [ spec requires: #( 'Yjs-WebSocket' ) ].
			spec
				group: 'default' with: #( 'Core' );
				group: 'Core' with: #( 'Yjs-Core' );
				group: 'Network' with: #( 'Yjs-WebSocket' );
				group: 'Tests' with: #( 'Yjs-Tests' );
				group: 'NetworkTests' with: #( 'Yjs-WebSocket-Tests' );
				group: 'Judge' with: #( 'Yjs-Judge' ) ]
]

{ #category : 'accessing' }
BaselineOfYjs >> commitOfZinc [
	"The WebSockets of Zinc are not in an image of Pharo, but the rest of Zinc is. So only their package is loaded, always the same one."

	^ 'f9fc6be8ad4f393fe314c3685ac16b4213864a02'
]
